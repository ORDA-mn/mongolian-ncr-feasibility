# Demo Guide — Mongolia custom features

Click-through steps for demoing the custom-build mockups on top of
the native platform. Section numbers follow the build phases in
`docs/DEVELOPMENT_LOG.md`, which holds each feature's design detail;
build phases 5, 6, 8 and 9 have no section of their own here (Phase 5's
registration changes are walked through in `STAKEHOLDER_DEMO_GUIDE.md`,
Phase A). For environment setup, resetting the stack, and credentials, see
`README_feasibility.md` first — this guide assumes a freshly reseeded
stack and a logged-in browser session. Every seeded user's password is
`DEMO_PASSWORD` (default `Demo1234!`); the accounts are listed in
`README_feasibility.md`, "Current credentials".

The seed creates the Ministry (`AUTHORITY_SECONDARY`) user,
`d.narantsetseg@mecc.gov.mn`, who gives the second signature throughout.

---

## Priority Demo (start here) — the report's headline custom builds, one flow, ~10 min

If you only have time for one walkthrough, run this one. It strings
together the pieces the technical report itself calls out as most
critical — the Executive Summary names the **Corresponding Adjustment
Module** and the **MRV Ingestion Gateway** as two of the report's three
most-important custom builds (the third, Cyrillic localization, isn't a
distinct clickable feature), and Conclusion #3 singles out the CA
module's **non-bypassable NDC ring-fence** as the headline claim of the
whole engagement. Dual-tier approval (NCR Reg. §8.19.3) and the JCM/CAD Trust
bilateral connectors (Sections 5.3 and 6) aren't side features here —
they're load-bearing steps *inside* the same transaction, which is the
point: this is one continuous, real cross-border ITMO transfer, not five
disconnected screens. The phase-by-phase sections below cover the same
ground in more depth plus the lower-priority items (domestic transfer,
lifecycle taxonomy, KYC, voluntary cancellation) if you have more time.

Assumes a freshly reseeded stack (`README_feasibility.md`) — the seed
script leaves a pending 500-credit international transfer to Japan with
Tier 3 Primary already signed, which this flow completes.

1. **RBAC / dual-tier approval (NCR Reg. §8.19.3), report Section 4.** Log in
   as **root** (`root@localhost.test`), go to **Credits → International
   Transfers** — the seed script's 500-credit request to Japan shows
   `Pending`; open the row's three-dot action menu and choose **Accept**
   (this only opens the review modal — it doesn't complete the transfer
   yet) to see the Tier 3 **Dual Sign-off** panel, which shows Primary
   already **Signed** (root signed it as part of seeding). Close the
   modal without clicking Proceed. Because that leg is done, this entry
   does *not* appear in root's own **Pending Sign-offs** queue — that
   queue is scoped to whichever signer still has an outstanding action,
   which is itself worth pointing out.
   > **What this shows:** NCR Reg. §8.19.3 = two separate officials required, no single
   > person (even root) can push it through alone; native platform only
   > supports single-level approval, this is fully custom; queue is scoped
   > per-signer, not a flat list of everything pending.
2. Log in as the **Ministry user** (`d.narantsetseg@mecc.gov.mn`,
   `AUTHORITY_SECONDARY`) and go to **Pending Sign-offs** — the same
   entry appears there as `INTERNATIONAL_TRANSFER #<id>` with Primary
   already **Signed**, since Secondary is the outstanding leg. Sign as
   **Secondary**. Tier 3 is now complete.
   > **What this shows:** different person, different org (Ministry, not the DNA/
   > NAMEM registry operator) — Climate Law Art. 8.3/11 and Chapter 8
   > §8.3.4 reserve legal decisions on high-risk actions to the Ministry,
   > distinct from NAMEM as operator, so the two-key control is a real
   > cross-org check, not a rubber stamp.
3. **CA module + non-bypassable ring-fence, report Section 5 / Conclusion
   #3.** Log in as **root**, go to **Credits → International Transfers**,
   open the action menu on the pending row, choose **Accept**, then
   **Proceed**. Behind this one click: the Tier 3 gate is re-checked
   server-side, then the Tier 4 CA/ring-fence check runs — genuinely
   blocking, not a best-effort side effect — then the credit block splits
   and the transfer completes.
   > **What this shows:** one click, three checks — Tier 3 re-verified server-side
   > (UI "Signed" isn't trusted on its own), then the CA ring-fence check
   > (Conclusion #3, headline claim of the report: Mongolia can't transfer
   > away credits it needs for its own NDC - nationally determined contribution), then the credit block splits.
   > This is the moment a live credit actually leaves the country.
4. **JCM bilateral connector, report Section 6.** Still on **Credits →
   International Transfers**, the completed row now has a **JCM Sync**
   column showing **Confirmed (Bilateral)** — this fired synchronously
   during Accept, before the ledger write, against the fake JCM responder.
   Point out Section 6.1's design principle: a bilateral partner outage
   never blocks Mongolia's own sovereign ledger write, it only changes
   which sync status gets recorded (see Phase 4.2 below to demo the
   failure path).
   > **What this shows:** Japan's JCM system has to acknowledge the transfer too
   > (bilateral half of Art. 6.2) — but Mongolia's ledger write already
   > happened first, a Japan-side outage only changes the sync status
   > shown, never blocks or rolls back Mongolia's own record.
5. **CA register + CAD Trust cross-registry sync, report Sections 5.3 and
   9.4.1 (double-counting prevention).** Go to **Corresponding
   Adjustment** — a new row exists, `Pending Approval`, "Foreign
   Organization" showing "JCM Secretariat / METI", and a **CAD Trust
   Sync** column showing **Synced** (fired automatically once the entry
   was confirmed). Sign the CA entry's own Tier 4 sign-off — Primary as
   root, Secondary as the Ministry user, both via **Pending Sign-offs** —
   and the row flips to **Confirmed**; the NDC Headroom card's "Confirmed
   Debits"/"Available for Transfer" figures update by 500 tCO2e in the
   same click.
   > **What this shows:** the CA entry is what stops Mongolia and Japan both
   > claiming the same tonne toward their NDCs (double-counting, the
   > reason Art. 6.2 exists); its own separate dual sign-off, not a reuse
   > of the transfer's; CAD Trust sync means it's visible outside Mongolia
   > too, not just internal bookkeeping; watch the NDC Headroom figures
   > drop live by 500 tCO2e once confirmed.
6. **Non-bypassable ring-fence, live.** This is the single most
   report-emphasized behavior (Conclusion #3), so show it actually
   blocking: on the CA Register page, **Edit configuration**, temporarily
   lower the NDC target to demo scale (e.g. `1000`, ring-fence `300`).
   As a Project Developer, from Credit Balance, submit a new **International Transfer**
   request larger than the resulting headroom, complete Tier 3 (steps
   1–2 above), then as the DNA attempt **Accept** after dual-signing — it's rejected with
   the shortfall named, no ledger or credit-block state changes, no CA
   entry created. Restore the real figures (`56,600,000` /
   `24,700,000`) afterward via the same control.
   > **What this shows:** everything so far was the happy path — this shows it
   > actually saying no. NDC target shrunk just to hit the ceiling in one
   > request. The DNA — highest privilege in the system, both sign-offs
   > already in hand — still can't push it through: rejected with the
   > exact shortfall named, nothing partial happens (no ledger write, no
   > credit-block change, no CA entry). This is a database-level
   > constraint, not a permission check root could route around.
7. **Serial number / credit lifecycle (mockup — see caveat below).** Go to
   **Credits → Credit Block Lifecycle** — the block from this transfer
   shows Lifecycle Status **Internationally Transferred** and a serial
   number ending **`-T62`** (Art. 6.2 use code), assigned at disposition,
   not at issuance.
   > **What this shows:** traceability — the `-T62` suffix is assigned at
   > disposition, not at minting, because this credit left under Art. 6.2;
   > an auditor in either country can read what happened to a credit and
   > under which article straight off the serial number, no transaction
   > history lookup needed.
   >
   > **Do not present this as implementing Art. 8.8.2.** `CreditLifecycleStatus`
   > has fifteen values, but they are not §8.8.2.1's fifteen — the match
   > in count is coincidence. Ours is a workflow enum (requested /
   > approved / rejected / cancelled, for retirement and for international
   > transfer); §8.8.2.1's is a unit-state enum (pending, issued, active,
   > authorized, escrowed, reserved, first-transfer-recorded, transferred,
   > cancelled, closed, suspended, expired, substituted, reversed,
   > invalidated). Only about four overlap. If asked, the honest answer is
   > that this demonstrates *that* per-credit lifecycle tracking and
   > disposition-time serial assignment work, not that Mongolia's
   > regulatory status list has been implemented. UNDP's v2.1 release
   > (September 2026) doesn't add a unit-state taxonomy either; see
   > `docs/ORDA_MODIFICATIONS.md`, "Relationship to upstream v2.1". Same caveat for
   > Art. 8.9.2, which is in any case permissive ("may contain") rather
   > than a mandatory format.

**Optional add-ons, if time allows (both named in the Executive Summary
alongside the CA module):**
- **MRV Ingestion Gateway** (report §7.1) — Phase 4.5 below, ~2 min:
  submit a Monitoring Report with the ADB MRV checkbox checked, show the
  verifier's Appendix step verifying it cryptographically.
- **KYC sanctions screening** (report Module 1) — Phase 4.4 below,
  ~1 min: open an org profile, show the KYC badge.

---

## Phase 1 — Eight-role RBAC + four-tier dual-signature mockup

Demonstrates report Section 4: designation-based roles layered on top of
the existing `CompanyRole`/`Role` model, and dual sign-off gating two
real irreversible actions (credit transfer, verification-report DNA
approval).

### 1. Show the Designation field on a user

1. Log in as **root** (`root@localhost.test`).
2. Go to **Users**, open Root's own profile or the Ministry user
   (`d.narantsetseg@mecc.gov.mn`).
3. Point out the **Designation** dropdown on the Add/Edit User form —
   `REGISTRY_ADMIN`, `A6_COMPLIANCE_OFFICER`, `DATA_REPORTING_OFFICER`,
   `IT_SECURITY_OFFICER`, `AUTHORITY_PRIMARY`, `AUTHORITY_SECONDARY`,
   `PROJECT_PARTICIPANT`, `VERIFIER` — additive to the existing
   `CompanyRole`/`Role` fields, not a replacement.

### 2. Dual sign-off on a credit transfer

1. Log in as a **Project Developer** — Tenuun Gerel Construction LLC
   (`o.munkhbat@tenuungerel.mn`), which holds MN006's issued credits.
2. Go to **Credits → Credit Balance**, open the action menu on a credit
   row, choose **Transfer** (a purely domestic transfer — the
   cross-border ITMO case is a separate flow, covered in Phase 2 below).
3. Fill in a receiving organization (e.g. Khangai Energy Partners LLC)
   and amount. Note the **Dual
   Sign-off (Registry Authority)** panel at the bottom — both Primary and
   Secondary show "Pending", and the button reads **Request sign-off**.
4. Click **Request sign-off**. The modal closes with a confirmation; switch
   users.
5. Log in as **root** (`AUTHORITY_PRIMARY`). Go to **Pending Sign-offs**
   (or the Dashboard's "My Pending Tasks" panel) — the transfer request
   appears there with its full context (from/to company, amount, block
   id, project) even though root never opened the transfer modal itself.
   Click **Sign as Primary**.
6. Log in as the **Ministry user** (`d.narantsetseg@mecc.gov.mn`,
   `AUTHORITY_SECONDARY`). Same Pending Sign-offs entry, click **Sign as
   Secondary**.
7. Back as the Project Developer, reopen the transfer modal on the same
   row — it lists the block's sign-off requests and selects the signed
   one: both rows show "Signed", the recipient and amount are filled in
   and locked, and the button reads **Transfer**. Complete the transfer;
   the request is then used up, and the next transfer needs a new one.

### 3. Dual sign-off on verification-report approval (credit issuance)

1. Log in as the project's **Third-Party Verifier** (for MN006, Japan
   Management Association, `k.tanaka@jma.or.jp`) or root, navigate to
   the project's Verification Report step
   (`Project Details` → the project → Verification stage).
2. On the DNA-approval screen (`AppendixStep`), the same Dual Sign-off
   panel gates the **Approve** button — this is the credit-issuance hook
   point (Tier 3 in the report's four-tier model).
3. Sign as Primary and Secondary the same way as above; approval only
   proceeds once both are signed.

**What this shows**: neither hook touches the underlying
`documentManagement/verify` or `creditTransactionsManagement/transfer`
endpoints — the gate is purely an additive frontend/approval-gate layer,
so single-signature flows for every other action are completely
unaffected.

---

## Phase 2 — Cross-border ITMO transfer + Corresponding Adjustment (CA)

Demonstrates report Section 5 (CA Module), Section 9.4.3 (NDC Headroom
Management), and the report's Tier 3/Tier 4 dual-signature split
(Section 5.2, steps 2–4) — a genuine two-step cross-border transfer
(Project Developer requests, DNA accepts), gated first by a Tier 3
dual-sign-off on the transfer volume, then by a Tier 4 CA/ring-fence
check that fires as part of the DNA's accept action.

A cross-border ITMO transfer is deliberately a **separate flow** from
the domestic Transfer used in Phase 1 — not the same action with an
optional flag. Under Article 6.2, a first ITMO transfer moves a *live*
credit to another Party's registry, which is a different real-world
event from a same-country transfer between two Mongolian companies; see
`docs/DEVELOPMENT_LOG.md`'s Corresponding Adjustment correction note for the full
reasoning (it's modeled on the platform's existing cross-border
*retirement* flow's shape — free-text country/organization, a real
DNA-approval gate — without reusing retirement's code, since retirement
and transfer are themselves distinct events).

The **Priority Demo** above is this flow's click path: steps 1–2
complete Tier 3 sign-off on the seeded 500-credit request to Japan, step 3
is the DNA's Accept, step 5 confirms the CA entry with its own Tier 4
sign-off, and step 6 shows the ring-fence blocking. What follows is the
detail it doesn't cover.

### Where things are

- As root, the **Credits** submenu has an **International Transfers**
  item, and the sidebar (for Authority-designated users) has a
  **Corresponding Adjustment** item.
- The seeded request shows its country and organization (JCM Secretariat /
  METI) because this flow was purpose-built to have a real bilateral
  counterparty, rather than reusing a second Mongolian company as a
  stand-in.
- **Corresponding Adjustment** is empty until the DNA accepts the
  transfer: Tier 4 fires at that point, not at request time. The entry it
  creates names "JCM Secretariat / METI" as its Foreign Organization, not
  a Mongolian company.

### The Accept modal

The Accept modal shows the request details plus a **Dual Sign-off
(Registry Authority)** panel for Tier 3. **Proceed** stays disabled until
both Primary and Secondary have signed, and the same check is enforced
server-side, not just by a disabled button. The CA entry's Tier 4
sign-off reuses the exact same sign-off infrastructure as Tier 3 (and
Phase 1's transfer gate); no new mechanism was built for it.

### Why the ring-fence demo needs demo-scale figures

The report's real NDC 3.0 figures are in the tens of millions of tCO2e —
about six orders of magnitude larger than any realistic seeded credit
amount — so the ring-fence's blocking exception (Draft Climate Law Art.
14.2) won't trigger naturally against demo-scale transfers. That's why
Priority Demo step 6 lowers the NDC target first: with a target of
`1000` tCO2e and a `300` ring-fence, Available for Transfer shows a small
number like `200 tCO2e`. The check fires only at the DNA's Accept, not at
request time, so the oversized request is accepted for sign-off and then
rejected with a message naming the shortfall (`Corresponding Adjustment
blocked: ...`). The transaction stays `Pending` and no CA entry is
created; direct DB inspection confirmed that a blocked accept leaves no
trace. Restore the real values afterward (56,600,000 / 24,700,000).

**What this shows**: both Tier 3 readiness and the Tier 4 ring-fence check
run synchronously *inside* the DNA's Accept action, before any ledger
write — genuine blocking pre-conditions, not best-effort side effects
that could drift out of sync with the real transfer state. Domestic
transfers (Phase 1) never touch any of this code path at all — the two
flows share no methods, only a similar shape.

---

## Phase 3 — Lifecycle Expansion (Project Timeline, Transfer Taxonomy, Credit Lifecycle, Serial Number Use Code)

Demonstrates the report's 14-status activity lifecycle, 15-status credit
lifecycle, §8.12.1.1 transfer taxonomy, and Art. 8.9 serial-number format
targets — see `docs/DEVELOPMENT_LOG.md`'s Phase 3 section for the corrected scope (the
real gap is narrower than the report assumed) and the four
subphases' design detail. All four subphases are additive: no existing
enum was renamed, no existing screen's behavior changed.

### 1. Post-authorisation project timeline (Phase 3.1)

1. Log in as **root**. Go to **Project Details**, open **MN006 —
   Introduction of 15MW Solar Power System near New Airport** (it has
   issued credits, a domestic transfer and the seeded international
   transfer, so its post-authorisation state is populated).
2. The status timeline has a **5th step, "Post-Authorisation"**
   (Custom Build badge, hover for details) — the four native steps to
   its left (Initial Notification → Validation Report) are unchanged.
3. Its tag shows the project's current post-authorisation state (e.g.
   "Credits Transferred") — this is computed live from the project's
   `creditIssued`/`creditRetired`/`creditTransferred`/
   `creditInternationallyTransferred` counters and its activities' monitoring/
   verification state, not a stored field the demo has to keep in sync
   by hand.

**What this shows**: the platform's real native pre-authorisation field
(`projectProposalStage`) already covers 26 statuses on its own — this
step only had to add the *post*-authorisation rollup (Monitoring →
Verification → Issuance → Transfer/Retire), which is the genuinely
missing piece.

### 2. Voluntary cancellation retirement type (Phase 3.2)

1. Log in as a **Project Developer** (`o.munkhbat@tenuungerel.mn`). Go
   to **Credits → Credit Balance**, open the action menu on a credit
   row, choose **Retire**.
2. In the retirement modal, note the **Retirement Type** radio group now
   has two options — **Cross-Border Transactions** (native) and
   **Voluntary Cancellation** (new). Pick **Voluntary Cancellation**,
   enter an amount, submit.
3. Log in as **root** (DNA), accept the pending retirement request
   (**Credits → Retirements**, action menu → Accept).
4. Back on **Credits → Retirements**, the request now shows status
   `Completed` with **Retirement Type: Voluntary Cancellations** — it
   stays visible in this same native table (the backing view was widened
   to include it) even though it's now typed differently on the backend
   from a compliance retirement.
5. Go to the new **Credits → Credit Transactions** page (Custom Build
   badge) — this is the only place all twelve `CreditTransactionTypesEnum`
   values are visible together, since every other credit table is
   pre-filtered to one type by its backing SQL view. Point out the
   colored **Type** tags: five are live — `Issued`, `Domestic
   Inter-Account Transfer`, `Transfer to Closure Account` (retirement),
   `International First Transfer`, and now `Transfer to Cancellation
   Account` (the voluntary cancellation just made). The other seven
   (Transfer to Article 6 International Registry, Other International
   Mitigation Purpose, Transfer to Reserve Account, Transfer to
   Government Account, Correction Transfer, Corresponding Adjustment
   Debit, Credit Block Split) exist for taxonomy completeness but have
   no live create-endpoint yet.

### 3. Credit block lifecycle status (Phase 3.3)

1. Go to the new **Credits → Credit Block Lifecycle** page (Custom Build
   badge) — no existing page lists individual credit blocks; every other
   credit table lists *transactions*, not blocks.
2. Point out the **Lifecycle Status** column progressing through the
   demo's actions so far: the original issued block shows `Split` (once
   any amount has been carved out of it), the amount retired in step 2
   above shows `Cancelled` (not `Retired` — because it was a voluntary
   cancellation, not a compliance retirement), and the amount
   internationally transferred in the Phase 2 demo shows
   `Internationally Transferred`.

**What this shows**: this is a genuinely new field
(`CreditBlocksEntity.creditLifecycleStatus`) — neither the existing
transaction status (4 values: Pending/Completed/Rejected/Cancelled) nor
anything else in the platform modeled the credit *unit's* own lifecycle
before this.

### 4. Serial number use code (Phase 3.4)

1. On either new page from steps 2-3, look at the **Serial No** column.
2. A freshly-issued block's serial number has 7 dash-separated
   components (no suffix). The block retired as a voluntary cancellation
   in step 2 has an **`-V`** suffix; the block from the Phase 2
   international transfer has a **`-T62`** suffix (Art. 6.2).
3. Both suffixes were added at the moment of *disposition* (retirement/
   transfer accept), not at issuance — a still-live, undisposed block
   never gets one.

**What this shows**: the use code intentionally isn't set at issuance,
because at that point a credit is generic — it doesn't yet know whether
it'll end up transferred internationally, used under Art. 6.4, or
voluntarily cancelled. This mirrors the CA module's own design (the
corresponding-adjustment debit fires at first transfer, not issuance).
This is also a **partial** implementation of the report's Art. 8.9
target — the format also calls for a separate Authorization Code
component, which the platform computes (`getAuthorizationId()`) but has
never embedded into a credit-block serial number.

---

## Phase 4 — Fake External-System Responders

Demonstrates the report's external-dependency items (JCM/JCMA, CAD Trust,
NDC/GHG tracking, KYC sanctions, MRV gateway) that are gated on real
bilateral credentials Mongolia doesn't have yet. Each subphase adds a fake
responder to a new `fake-external` container (port 3200, `docker compose
ps` should show it healthy alongside the other 5) so the corresponding
connector screen is clickable end-to-end with simulated data, not a static
placeholder — see `docs/DEVELOPMENT_LOG.md`'s Phase 4 section for the full design and the
correction note on why `cadt.api.service.ts` (the codebase's one existing
"real outbound sync" client) couldn't be reused as-is.

**Note on the `curl` steps below:** `docker-compose.yml` binds the
`fake-external` container to `127.0.0.1:3200` only. The
`http://localhost:3200/...` commands therefore work on the machine running
the stack (or over an SSH tunnel, e.g. `ssh -L 3200:127.0.0.1:3200
<server>`), not from another machine on the network.

### 1. CAD Trust sync status on the CA Register page (Phase 4.1)

Demonstrates report Section 5.3 (Unit Events) and Table 9.1's DC-2 control
(cross-registry deduplication), plus the report's own documented Open Risk
(Section 9.4.1: no fallback procedure defined for a CAD Trust sync
failure).

1. Log in as **root**, go to **Corresponding Adjustment**. The CA Register
   table has a **CAD Trust Sync** column (hover the info icon for
   context).
2. A CONFIRMED entry (e.g. the seeded 500-credit Japan transfer, once its
   Tier 4 sign-off is complete — see Priority Demo step 5) shows **Synced** —
   this fired automatically the moment the entry was confirmed, against
   the fake CAD Trust responder (`GET
   http://localhost:3200/fake-external/cadtrust/registry-view` shows the
   event landed, alongside two seeded "other registry" entries used to
   demo the cross-registry view).
3. To demo the report's own documented failure mode: `curl -X POST
   "http://localhost:3200/fake-external/cadtrust/_admin/toggle-failure?fail=true"`
   (a demo-only admin toggle on the fake responder, not part of the
   simulated external API surface), then refresh the page — the entry now
   shows **Failed** with a **Retry Sync** button.
4. Toggle the responder back (`...?fail=false`) and click **Retry Sync** —
   the entry flips back to **Synced** live, no page reload needed.

**What this shows**: the sync is fire-and-log, not blocking — a CAD Trust
outage never reopens or reverses an already-CONFIRMED CA entry, matching
the report's own Phase 1 "manual reconciliation" framing for CAD Trust
(Section 5.4) as distinct from the Tier 4 ring-fence check's genuinely
blocking semantics (Phase 2 above). The **Retry Sync** action is a real
recovery mechanism for exactly the gap the report's own Section 9.4.1 Open
Risk flags as undocumented.

### 2. JCM/JCMA bilateral sync on International Transfers (Phase 4.2)

Demonstrates report Section 6 (JCM/JCMA API Custom Connector Design), in
particular the "ITMO Transfer Record" flow (Table 6.2) and Section 6.1's
own retry/fallback design ("Mongolia's sovereign record is not held
hostage to a bilateral partner's system availability").

1. Log in as a **Project Developer** (`o.munkhbat@tenuungerel.mn`),
   submit a new **International Transfer** request (Credits → Credit
   Balance → action menu), then complete Tier 3 sign-off (Primary +
   Secondary, as in Priority Demo steps 1–2) and have the DNA **Accept**
   it (Priority Demo step 3).
2. Go to **Credits → International Transfers**. The completed row now has
   a **JCM Sync** column showing **Confirmed (Bilateral)** — hover for the
   JCM Secretariat's confirmation reference. This call fired synchronously
   during Accept, before the real ledger write, against the fake JCM
   responder (`http://localhost:3200/fake-external/jcm/transfers`).
3. To demo the report's own documented fallback: `curl -X POST
   "http://localhost:3200/fake-external/jcm/_admin/toggle-failure?fail=true"`
   (demo-only admin toggle, not part of the simulated external API
   surface), then repeat steps 1-2 with a new transfer request — the
   completed row now shows **Pending Bilateral Confirmation** instead.
4. Restore the responder (`...?fail=false`) afterward.

**What this shows**: the accept **still succeeds** in both cases — the JCM
call result only changes which sync status is recorded, never whether the
sovereign ledger write happens. This is a direct implementation of the
report's own Section 6.1 language: a bilateral partner's system outage
never blocks Mongolia's own registry from recording a transfer, it only
flags the row for manual reconciliation with JCMA.

### 3. NDC tracking / GHG inventory sync (Phase 4.3)

Demonstrates report §7.1's "NDC 3.0 Sectoral Targets" and "National GHG
Inventory" domestic data sources, and Art. 8.24-25 (NDC/GHG Inventory
Linkage) — grouped since both are read-only feeds into the same NDC
Headroom configuration the CA module (Phase 2) already exposes.

1. Log in as **root**, go to **Corresponding Adjustment**. The NDC
   Headroom card has a **Sync from NDC Tracking System** button
   (Authority-only), next to the existing **Edit configuration** button
   from Phase 2.
2. Click it — the NDC Target and Domestic Reserve Ring-fence figures
   refresh from the fake MECC NDC Tracking Framework responder, and a
   **"Last synced: ... · source: MECC NDC Tracking Framework"** line
   appears below the stats row.

**What this shows**: this is a second provenance for the same configuration
Phase 2 already made editable — not a new parallel data model. The manual
**Edit configuration** control still exists and is still the mechanism for
demoing the ring-fence block at realistic demo credit scale (Priority
Demo step 6) — syncing from NDC tracking uses the real report figures, which are
too large to trigger the block at demo scale on their own.

### 4. KYC sanctions screening (Phase 4.4)

Demonstrates report Module 1's KYC layer and §7.3's GASR legal-entity-
register data source. Screened once at organisation registration, shown
as a badge — never a blocking gate in this demo.

The seed doesn't create a flagged organisation, so register one
yourself: at `/registerCompany` (public, no login), register an
organisation named exactly **Sanctioned Test Holdings LLC**, using a tax
ID and emails not already in the seed. That name is the one entry in the
fake KYC responder's in-memory deny-list
(`backend/services/src/fake-external-systems/kyc.controller.ts`; matching
ignores case) and deliberately isn't used by any seed script.

1. Log in as **root**, go to **Organisations**. The new row shows
   `Pending`, since no DNA has approved it — that's unrelated to KYC.
2. Open its profile — a **KYC: Flagged** badge shows under the Pending
   status badge; hover for the screening timestamp.
3. Open any seeded organisation's profile (e.g. Tenuun Gerel
   Construction LLC) — it shows **KYC: Clear**. The seed registers every
   organisation through the same screened registration endpoint.

**What this shows**: registration succeeded identically in both cases — a
FLAGGED result is recorded for the Registry Authority to review, but
doesn't itself block an organisation from registering, matching the
report's own framing of KYC as a screening layer.

### 5. MRV cryptographic gateway (Phase 4.5)

Demonstrates the report's "One-Way Cryptographic MRV Ingestion Gateway"
(§7.1, ADB National MRV Framework Output).

1. Log in as MN006's **Project Developer** (`o.munkhbat@tenuungerel.mn`),
   submit a new Monitoring Report (or edit a pending one). On the last
   step (**Appendix**), check **"Sourced from ADB MRV Framework
   (cryptographically signed)"** before submitting.
2. Log in as the project's **Third-Party Verifier** (Japan Management
   Association, `k.tanaka@jma.or.jp`), open **Project Details** → the pending
   Monitoring Report → **VERIFY**, click through to the **Appendix**
   step. **MRV Gateway Verification: ✓ Verified** shows — this fired
   synchronously at submission time (report §7.1), calling the fake
   gateway (`http://localhost:3200/fake-external/mrv/sign` then
   `/verify`), not something computed at view time.
3. Submit a Monitoring Report **without** checking the box — its Appendix
   step shows **MRV Gateway Verification: N/A**, since this demo's other
   monitoring reports don't originate from the ADB MRV framework.
4. To demo a signature mismatch: `curl -X POST
   "http://localhost:3200/fake-external/mrv/_admin/toggle-failure?fail=true"`
   (demo-only admin toggle), then submit a new MRV-sourced report — its
   Appendix step shows **MRV Gateway Verification: ✗ Failed**. Restore the
   responder (`...?fail=false`) afterward.

**What this shows**: this is a verification status attached to the report,
not a new approval gate — the verifier's Approve/Reject buttons are unaffected
either way, since not every monitoring report in this demo (or in a real
deployment) originates from the ADB MRV framework specifically.

---

## Phase 7 — National Registry Accounts (§8.5.2 Reserve/Adaptation/Government withholding)

Demonstrates §8.5.2 ("Types of registry accounts") of the draft NCR
regulation (`context/БҮЛЭГ 8. ... .docx.md`) — see `docs/DEVELOPMENT_LOG.md`'s Phase 7
section for the full design, including the correction that the live
issuance path is `ProgrammeLedgerService.issueCredits`, not the
composite-key account-tag system that turned out to belong to dead
Programme-era code.

No percentage is specified anywhere in the draft NCR regulation or the
Phase 2 Technical Report — §8.14.3 defers the Reserve rate to a future
risk-assessment methodology, and the Technical Report defers it to future
"Art. 8.3.5 subsidiary instruments." `scripts/seed-demo-data.sh`
(`docs/DEVELOPMENT_LOG.md` Phase 9) configures **illustrative placeholder percentages** (Reserve
10%, Adaptation 5%, Government 5%) as part of the standard seed run, so
National Accounts shows real non-zero balances out of the box — these are
made-up demo values, not a claim about Mongolia's actual future rates. To
change the percentages, see step 1 below.

**Prerequisite**: withholding only takes effect if a company with role
**Ministry** exists (`CompanyRole.MINISTRY` — distinct from the DNA/NAMEM
root company, see `docs/DEVELOPMENT_LOG.md` Phase 6). `scripts/seed-demo-data.sh`
seeds this company — Ministry of Environment and Climate Change (MECC),
admin `s.bold@mecc.gov.mn` — as part of the standard org registration/
approval step, so it exists by default in a freshly-seeded stack. Without
it, issuance proceeds unwithheld and a warning is logged rather than
failing — to add one, create it via
**Organisation → Add New** with role **Ministry** before configuring a
withholding percentage.

1. Already done by the seed script, so this step is only needed to change
   the percentages. Log in as **root** (Designated National Authority /
   NAMEM) or the **Ministry** (MECC) user (`s.bold@mecc.gov.mn`) —
   `updateAccountConfig` and the full `nationalAccounts` breakdown are
   restricted to these two roles, everyone else gets a 403. Get a token
   with `TOKEN=$(curl -s -X POST http://localhost:3000/national/auth/login
   -H "Content-Type: application/json" -d
   '{"username":"root@localhost.test","password":"Demo1234!"}' | jq -r
   .access_token)`, then configure a
   Reserve withholding percentage: `curl -X POST
   http://localhost:3000/national/creditTransactionsManagement/updateAccountConfig
   -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json"
   -d '{"accountType":"reserve","withholdingPercentage":10}'` (repeat with
   `"adaptation"` and `"local"` — Government's national/policy share, §8.15
   — for the other two withheld accounts, e.g. 5% and 5%). Combined, the
   three percentages are capped at 100 — a request that would push the
   total over 100 is rejected. A UI for this is not built in this pass —
   it's an admin API call, matching this phase's deliberately scoped-down
   surface.
2. As a **Project Developer**, take a project through Monitoring Report →
   Verification Report → **DNA approves the Verification Report** (the
   same credit-issuance trigger as step 11 of Phase B in
   `STAKEHOLDER_DEMO_GUIDE.md`).
3. Go to **Credits → Credit Balance** as the PD — the new block reflects
   the **net** amount (verified amount minus the configured Reserve/
   Adaptation/Government percentages), not the full verified figure.
4. Log in as **root** or the Ministry user, go to **Credits → National
   Accounts** — Reserve, Adaptation, and Government rows show the withheld
   amounts, owned by the Ministry company. The remaining 6 government-scoped
   account types from §8.5.2 (Pending, Cancellation, Closure, OMGE,
   Suspense, Transfer) show at a real **zero balance** rather than being
   hidden — the full taxonomy is visible even though only these three
   currently have real activity (the rest are deferred, see
   `docs/HANDOVER.md`, Known limitations). Holding (§8.5.2 item 1) isn't in this
   table — it's per-participant and already shown on Credit Balance.
5. Visit the public homepage (no login) — a **National Reserve Account
   Balance** stat card near the bottom shows the same Reserve total,
   unauthenticated, per §8.14.6's public-disclosure requirement.

**What this shows**: `project.creditIssued`/`creditBalance` (shown on the
project timeline from Phase 3.1) still reflect the **gross** verified
amount — only the participant's spendable credit-block balance and the
ledger-replicated `company.creditBalance` reflect the net-of-withholding
figure. This gross/net split is the one behavior change from this phase
that affects existing screens; everything else is additive.

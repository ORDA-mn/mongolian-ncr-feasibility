# Stakeholder Demo Walkthrough — From Zero to Full Registry

A from-scratch onboarding script for viewers who have **not** read the
feasibility report and don't already know this platform, using **real
data from an actual registered JCM Mongolia project** as its worked
example. The example throughout is **MN007 —
"Installation of 5MW solar PV system and 3.6MWh battery energy storage
system in Zavkhan Province"** — the most recently registered Mongolia
project on Japan's public JCM registry
(https://www.jcm.go.jp/jc/projects/mn007/, registered 25 Jun 2026). Every
project name, org name, location, methodology, emission-reduction figure,
validation finding, and credit total below is the real, publicly-filed
value for that project — see `context/jcm-mongolia-projects/MN007/` for
the source PDFs this is drawn from.

If your audience already understands
the UNDP registry and just wants the Mongolia-specific custom-build pitch,
use `DEMO_GUIDE.md` instead — it's shorter and assumes that background.

This guide covers the **native platform** (the parts of the UNDP DPG v2.0
registry that already work out of the box, unmodified for Mongolia) end
to end, then hands off to `DEMO_GUIDE.md` for the **custom-build**
mockups (the pieces the feasibility report identified as gaps). Every
custom-build step is labeled **(Custom Build)** and links out rather than
repeating the click path, so the two guides don't drift apart as those
features evolve.

For environment setup, resetting the stack, and current credentials, see
**`README_feasibility.md`** first — this guide assumes a freshly reseeded
stack. Every seeded user's password is `DEMO_PASSWORD` (default
`Demo1234!`); the accounts are listed in `README_feasibility.md`, "Current
credentials". **MN007 itself is not pre-seeded** — unlike the 5 JCM
Mongolia projects that are (MN002–MN006, by `scripts/seed-demo-data-jcm.sh`;
MN001 was dropped at the JCM secretariat's request), it's reserved as
this guide's live worked example, so the values below are genuinely
entered live rather than narrated from a pre-existing record.

## Who's in the room — the three-actor model

Every action in this registry belongs to one of three institutional
actors. Point this out early — nearly everything that follows is just
these three actors handing a project off to one another:

| Actor | Platform role | Represents (Mongolia context) |
| --- | --- | --- |
| **DNA** (Designated National Authority) | `CompanyRole.DESIGNATED_NATIONAL_AUTHORITY` | National Agency for Meteorology and Environmental Monitoring (NAMEM) — approves organisations, approves every stage of a project, approves credit transfers/retirements, the only actor with Reports access |
| **Project Developer (PD)** | `CompanyRole.PROJECT_DEVELOPER` | The company running the carbon project (e.g. a solar plant operator) — submits all the project documents, holds and transfers/retires its own credits |
| **Third-Party Verifier** | `CompanyRole.INDEPENDENT_CERTIFIER` | The verification body — validates the project design and verifies the monitoring data that triggers credit issuance |

A fourth role, **Ministry (`AUTHORITY_SECONDARY`)**, only appears in the
Custom Build phases (Phase D) — it's a second signer inside the DNA
company, part of the dual-signature mockup, not a native concept.

Each user also has a native `Role` — **Root/Admin/Manager/ViewOnly** —
layered on top of their company's actor type; only Admin (or Root)
users can submit/approve documents, which is why every step below says
"as Admin."

You'll also see a translucent **"Custom Build" badge** on some screens
during Phase D — that's this fork's own convention for flagging
Mongolia-specific mockups inline, so stakeholders can tell native from
prototype themselves for the rest of a self-guided click-through.

---

## Shorter routes through this guide

Pick one based on how much time you have — every phase after Phase 0 can
be dropped without breaking the flow of what's left:

- **~45 min, full comprehensive**: Phase 0 + A + B + C + all of Phase D.
- **~30 min, native platform only**: Phase 0 + A + B + C. Leaves
  stakeholders understanding the whole native platform and their own
  role completely; save the custom-build pitch for a follow-up session.
- **~20 min, time-constrained**: `./scripts/seed-all.sh` already runs
  `scripts/seed-phase-a-jcm.sh`, which pre-seeds Phase A's org
  already-Active, so you can skip its live registration walkthrough — narrate steps 1-5
  from the pre-seeded org instead, still do step 6 (Add User) live. Then:
  Phase 0 (trimmed to the actor table) + Phase B abbreviated (do INF and
  one DNA approval live, narrate the rest of the chain on one of the
  pre-seeded real JCM projects instead of repeating every wizard — e.g.
  MN005, the simplest, in `scripts/seed-demo-data-jcm.sh`) +
  `DEMO_GUIDE.md`'s **Priority Demo** section for the custom-build
  headline claims.

---

## Phase 0 — Orientation (~5 min, don't skip)

1. Walk through the actor table above — who the DNA, PD and verifier represent, and
   that a project's entire life is just these three handing it off to
   one another in sequence.
2. Log everyone into the app once so the login screen and the
   Homepage (`/`) are familiar before diving into role-switching.
3. Mention the Custom Build badge convention (above) so it doesn't need
   re-explaining later, during Phase D.

No architecture, no database, no API talk in this phase — it's pure
UI/role orientation.

---

## Phase A — Organisation onboarding (native) (~5-7 min)

Demonstrates how a new company gets into the registry at all, and
introduces the Users/Roles model before Phase B needs it.

> **Already seeded?** `./scripts/seed-all.sh` runs
> `scripts/seed-phase-a-jcm.sh`, which registers and DNA-approves the org
> below — plus Japan Quality Assurance Organization, the verifier named in
> Phase B step 1, so that dropdown is pre-populated too. On a stack
> seeded that way, registering Taishir again fails as a duplicate. Either
> narrate steps 1-5 from the already-Active Taishir org (the **~20 min**
> route above), or register a different company live using the second
> sample record in the KHUR responder: Name `Everyday Farm LLC` (a real
> MN003 participant), Tax ID `5010030`, with your own email addresses. To
> register Taishir itself live, seed with `seed-demo-data.sh` and
> `seed-demo-data-jcm.sh` only. Still do step 6 live either way.

1. Open an incognito/private window (so you don't disturb your logged-in
   sessions) and go to **`/registerCompany`** — the public self-service
   registration form, open with no login required.
2. **Step 1 — Organisation Details.** Copy-paste values (they register
   cleanly only on a stack where Taishir isn't already pre-seeded — see
   the note above) — this is the real project developer of JCM project MN007,
   renamed from Bogd River Hydroelectric Power Plant LLC during
   validation:

   | Field | Value |
   | --- | --- |
   | Name | `Taishir Green Energy State-Owned JSC` |
   | Tax ID | `5010020` |
   | Registration Payment ID | `5020020` |
   | Email | `contact@taishirenergy.mn` |
   | Website | `taishirenergy.mn` (the `https://` prefix is added for you) |
   | Company Logo | required — upload any JPEG/PNG on hand, there's no real-logo requirement for the demo |
   | Role | **Project Developer** |
   | Phone Number | already defaults to the Mongolia flag/`+976` — type `7000 1122` |
   | Fax Number | optional, can leave blank |
   | Province | `Zavkhan` (multi-select — the dropdown is now backed by real aimags) |
   | Address | `Uliastai, Zavkhan Province, Mongolia` |
   | State Registration Certificate / Charter Document / Authorized Representative's Decision | all three required — upload any PDF/JPEG/PNG on hand, no real-document requirement for the demo (Chapter 8.6 alignment, `docs/DEVELOPMENT_LOG.md` Phase 5) |
   | Beneficial Owner Information | leave blank — KHUR fills it from the registry lookup (shown in step 5) |

   Click into the Province field, select **Zavkhan**, then click elsewhere
   (or press Escape) to close its dropdown *before* clicking into
   Address — the two fields sit close together, and typing while the
   Province dropdown is still open lands the text in its search box
   instead and can pick up an extra unwanted aimag.

   Click **Next**.
3. **Step 2 — Organisation Admin Details.** This creates the org's first
   login — named for the real Managing Director interviewed in MN007's
   validation report:

   | Field | Value |
   | --- | --- |
   | Name | `A. Duger` |
   | Phone Number | optional — `9911 2233` if you want it filled |
   | Position / Title | `Managing Director` |
   | Email | `a.duger@taishirenergy.mn` (this becomes the org's first login; with email disabled, its random password appears only in the `national` container's log — see `README_feasibility.md`, "Passwords are fixed, not scraped from logs" — so plan to log in as this user later rather than live during the demo) |

   Check all three declaration boxes (AML/sanctions, conflict of
   interest, terms of use) — all three are required to submit (Chapter
   8.6 alignment, `docs/DEVELOPMENT_LOG.md` Phase 5).

   Click **Submit**.
4. Log in as **root** (DNA), go to **Organisations** — the new org appears
   with status **Pending**.
5. Open its Company Profile (or the item under **My Pending Tasks** on the
   dashboard) and click **Approve** (a remarks modal appears — DNA approval is what moves a company from
   `PENDING` to `ACTIVE`; every org, PD or verifier, goes through this same
   gate). Status flips to **Active**. You'll also see **KYC: Clear** and
   **KHUR: ACTIVE** badges under the company name (taxId `5010020`
   matches the KHUR responder's record, see `docs/DEVELOPMENT_LOG.md`
   Phase 5) — both carry the **Custom Build** badge (Phase D.6): real
   sanctions-screening and legal-entity-lookup calls to fake responders,
   not native platform behavior. The uploaded registration documents also
   show on this profile, above the KYC/KHUR badges, and so does the
   beneficial owner — **State of Mongolia**, retrieved from KHUR rather
   than typed on the form.
6. Still on **root**, go to **Users** → **Add User**, and show the
   invite form (name, email, **Role**: Admin/Manager/Viewer, phone, and a
   **Designation** select marked Custom Build — see Phase D.1). Point out
   that only an **Admin** (or Root) user can submit or approve
   documents — Manager/Viewer are read-scoped. This is the native permission model Phase B's actors all
   operate under.

**What this shows**: registration succeeding doesn't mean the org can act
yet — DNA approval is a real, blocking gate on every organisation before
it can do anything else in the registry.

---

## Phase B — Full project lifecycle, live (native) (~20-25 min, the core of the demo)

The centerpiece: the real `documentManagement` chain that every carbon
project in this registry goes through, end to end, live, switching
logins at each actor boundary. Use the Project Developer org approved in
Phase A (or any other pre-approved PD org, if you'd rather not depend on
Phase A having gone smoothly).

At each step below: name the actor performing it, its one-sentence
purpose, and glance at the Project Details page's status/audit trail to
show the paper trail accumulating — this is what makes the chain feel
like one continuous project story rather than disconnected forms.

1. **Initial Notification Form (INF)** — as the **PD**'s Admin user, go
   to **Project Details** and click **ADD PROJECT**. The form is a
   **single "Project Details" step**. (A multi-section
   Financing/Activity/Co-Benefits form also exists in the codebase but
   isn't wired up to any route.)
   Copy-paste values (pick a different Title each run if the stack
   hasn't been reseeded, to avoid confusion with the pre-seeded real
   projects) — these are MN007's actual filed values:

   | Field | Value |
   | --- | --- |
   | Title | `Installation of 5MW solar PV system and 3.6MWh battery energy storage system in Zavkhan Province` |
   | Crediting pathway | `Article 6.2 — cooperative approach (ITMO)` (display only; not saved — see `docs/CUSTOM_FEATURES.md`, Other changes) |
   | Sector | `Energy` |
   | Sectoral Scope | `Energy Industries (Renewable – / Non-Renewable Sources)` |
   | Province | `Zavkhan` |
   | District | any option offered once Zavkhan is picked (real project spans Aldarkhaan District (solar PV) and Uliastai District (BESS)) |
   | City/Town | any option offered once District is picked |
   | Postal/ZIP Code | any option offered |
   | Street Name and Number | `Uliastai, Zavkhan Province` |
   | Geography of the Project | `Single Location` |
   | Current Status of Project | `Installation` (the form offers Proposal Stage, Procurement, Construction and Installation; the real project has been operating since 25 Nov 2022) |
   | Project Status Description | `5MW solar PV system and 3.6MWh battery energy storage system (BESS), 30km apart via the grid, connected to the Altai-Uliastai Energy System.` (optional) |
   | Project Location | draw an area near Uliastai: click the polygon tool at the map's top right (if the first click doesn't activate it, click it again), click three or more points, and double-click the last one. A single click on the map isn't accepted. Real coordinates: PV at 47°35'53.4"N 96°28'38.7"E, BESS at 47°43'28.7"N 96°50'54.1"E |
   | Project Start Date | any future date (real start date was 25 Nov 2022) |
   | Select the third-party verifiers | pick **Japan Quality Assurance Organization (JQA)**, MN007's real verifier — pre-seeded and Active by `./scripts/seed-all.sh` (via `scripts/seed-phase-a-jcm.sh`); otherwise register one under that name |
   | Estimated Project Cost (USD) | `3000000` |
   | Brief Description of the Proposed Project | `Newly installed 5 MW solar PV system, 3.6 MWh battery energy storage system (BESS), and energy management system (EMS) connecting to the Altai-Uliastai Energy System, of which fossil fuel power generation is the main source for their electricity — the first project in Mongolia to pair BESS with utility-scale renewable generation.` |
   | Name of the Project Developer, Email, Address, Telephone, Website, Contact Person | pre-filled from the logged-in organisation; check them against the values below |
   | Name of the Project Developer | `Taishir Green Energy State-Owned JSC` (or your Phase A org name) |
   | Email | `contact@taishirenergy.mn` |
   | Address | `Uliastai, Zavkhan Province, Mongolia` |
   | Telephone | `+976 7000 1122` |
   | Fax | optional — leave blank, or `+976 1145 0044` |
   | Website | `https://taishirenergy.mn` |
   | Contact Person | `A. Duger` |

   Submit. Status → **Pending**.
2. **DNA approves the INF** — as **root**, open the project, **Approve**.
   A "No Objection Letter" PDF is auto-generated. Status → **Approved**.
3. **Project Design Document (PDD)** — as the **PD**, open the project,
   start the PDD — an 8-step wizard (Basic Information, Description of
   Project Activity, Methodologies/Baselines, Crediting Period,
   Environmental Impacts, Local Stakeholder Consultation, Approval &
   Authorization, Appendix). Basic identity fields carry over from the
   INF, but step 1's **Location of Project Activity** block does not: it
   needs the location name, site number, Province, District, City/Town
   and a drawn map area (same polygon tool as the INF). Copy-paste values for the
   rest, step by step — all real, drawn from MN007's actual filed PDD:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Applied methodologies and standardized baselines | `MN_AM004: Installation of solar photovoltaic system and battery energy storage system, Version 01.0` |
   | | Estimated amount of annual average GHG emission reductions | `5,727 tCO2e/year (average years 2023-2031; 57,270 tCO2e total over the 10-year crediting period)` |
   | | PDD Completion Date | any future date |
   | | Host Party | `Mongolia` |
   | 1 Description of Project Activity | Purpose and General Description | `As part of the Upscaling Renewable Energy Sector Project financed by the Asian Development Bank (ADB), supported by the Japan Fund for the Joint Crediting Mechanism (JFJCM), the project has newly installed a 5 MW solar PV system, 3.6 MWh battery energy storage system (BESS), and energy management system (EMS) connecting to the Altai-Uliastai Energy System, in Uliastai soum and Aldarkhaan District, Zavkhan Province.` |
   | | Location of Project Activity / Site No | `Aldarkhaan District solar PV site / Uliastai District BESS site` / `MN007-01` |
   | | Technologies/Measures | `5MW solar PV system + 3.6MWh battery energy storage system (BESS) + energy management system (EMS); electricity generated by the PV system is charged to the BESS via the grid during the day, then discharged to the grid at night.` |
   | | Parties Involved / Project Participants | `Mongolia` / `Ministry of Energy and Taishir Green Energy State-Owned JSC` |
   | | Public funding of project Activity | `Fully financed by a grant from the JFJCM of ADB, a trust fund contributed by the Government of Japan.` |
   | | History of Project activity | `The BESS was developed by NGK Insulators, Ltd. and the EMS by JGC Corporation; both provided O&M training to the operator (formerly Bogd River Hydroelectric Power Plant LLC).` |
   | | Debundling | `This project is not a debundled component of a larger project activity.` |
   | 2 Methodologies/Baselines (this step has ~45 required fields — the form makes most of them look optional-sized, but every box below throws a validation error if left blank) | References to methodologies | `MN_AM004, Version 01.0, Installation of solar photovoltaic system and battery energy storage system` |
   | | Applicability of methodologies | `The project newly installs a solar PV system, BESS, and EMS replacing grid electricity sourced from fossil fuel thermal power generation, with monitoring equipment installed and PV modules certified per IEC 61215/61730-1/61730-2 — meeting all MN_AM004 eligibility criteria.` |
   | | *Gas Emissions table — Baseline Emission Source* | |
   | | Source (large text box) | `Consumption of grid electricity from the Altai-Uliastai Energy System, of which fossil fuel power generation is the main source.` |
   | | GHGs included | CO2 `Yes`, CH4/N2O/Other `No` |
   | | Justification — CO2 | `CO2 is the relevant GHG associated with grid electricity displaced by the project.` |
   | | Justification — CH4 | `Not significant for this source category.` |
   | | Justification — N2O | `Not significant for this source category.` |
   | | Justification — Other | `No other GHGs are relevant to this source category.` |
   | | *Gas Emissions table — Project Emission Source* | |
   | | Source (large text box) | `Auxiliary electricity consumption to maintain BESS operation (negligible; discharged BESS electricity is net of this consumption).` |
   | | GHGs included | CO2/CH4/N2O/Other all `No` |
   | | Justification — CO2/CH4/N2O/Other (4 boxes) | `BESS auxiliary consumption is negligible and results in no significant direct [CO2 / CH4 / N2O / other] emissions.` (swap the gas name into each box) |
   | | Description of baseline scenario | `Continued grid electricity supply from the Altai-Uliastai Energy System, of which fossil fuel thermal power generation is the main source.` |
   | | Demonstration of additionality | `This is the first project in Mongolia to pair battery storage with utility-scale renewable generation; the state-of-the-art BESS and EMS technology was introduced through a JFJCM/ADB grant.` |
   | | Estimation of emission reductions | `ERy = REy − PEy, where REy is grid electricity displaced (MWh) multiplied by the reference CO2 emission factor of the grid (EFgrid = 0.68 tCO2/MWh), and PEy is the (near-zero) auxiliary electricity consumed to operate the BESS.` |
   | | Explanation of methodological choices | `MN_AM004 Version 01.0 was selected as it directly applies to newly installed solar PV + BESS systems replacing grid electricity sourced from fossil fuel thermal power generation, applying "Option 2: PV system(s) and BESS(s) are not co-located" since the two sites are ~30km apart via the grid.` |
   | | *Data and parameters fixed ex ante (one row required)* | |
   | | Data/Parameter | `EFgrid` |
   | | Data Unit | `tCO2/MWh` |
   | | Description | `The reference CO2 emission factor of grid and captive electricity` |
   | | Data Source | `Applied methodology default: 0.68 tCO2/MWh for renewable energy systems connected to the national grid (AUES) not connected to a captive power generator.` |
   | | Choice of Data/Measurement Methods | `Selected from the applied methodology's default emission factor table based on the type of grid connection.` |
   | | Value(s) Applied | `0.68` |
   | | Purpose of Data | `Calculation of baseline (reference) emissions` |
   | | Comments | `Value fixed for the crediting period following validation.` |
   | | Ex ante calculation | `Ex-ante annual emission reductions estimated at 5,727 tCO2e/year (2023-2031), totalling 57,270 tCO2e over the 10-year crediting period.` |
   | | *Estimated net GHG emission reductions table (one year row required — Net/Total/Average columns are disabled and auto-fill once you enter this row, no action needed there)* | |
   | | Year | `2023` |
   | | Estimated Baseline Emissions (tCO2e) | `5727` |
   | | Estimated Project Emissions (tCO2e) | `0` |
   | | Estimated Leakage Emissions (tCO2e) | `0` |
   | | Monitoring Plan (large text box) | `Continuous monitoring of electricity generated by the solar PV system (EGi,pv,p), electricity sent from the grid to the BESS for charging (ECj,pv,p), and electricity discharged from the BESS to the grid (EDj,pv,p), each measured via calibrated electricity meters and recorded via the EMS/SCADA system.` |
   | | *Data and parameters monitored (one row required)* | |
   | | Data/Parameter | `EGi,pv,p / ECj,pv,p / EDj,pv,p` |
   | | Data Unit | `MWh/p` |
   | | Description | `Quantity of electricity generated by the solar PV system, sent from the grid to the BESS for charging, and discharged from the BESS to the grid, during the period p` |
   | | Data Source | `Electricity meters at the solar PV and BESS sites` |
   | | Choice of Data/Measurement Methods | `Continuous measurement via calibrated electricity meters, recorded via the EMS and read electronically from the SCADA system.` |
   | | Frequency of Monitoring/Recording | `Continuous` |
   | | Value(s) Applied | `EFgrid fixed at 0.68 tCO2/MWh; electricity values measured continuously` |
   | | Monitoring Equipment | `Electricity meters, calibrated per Mongolian national regulation` |
   | | QA/QC Procedures | `Electricity meters calibrated at an interval following Mongolian national regulations; daily readings recorded electronically via the EMS.` |
   | | Purpose of Data | `Calculation of baseline and project emission reductions` |
   | | Calculation Method | `ERy = EGy × EFgrid, using metered net electricity generated and displaced to the grid.` |
   | | Comments | `Monitoring system experienced early instability; reductions were not calculated for 25 Nov 2022 - 30 Sep 2023 as a result (see the real Verification Report, Section C.4).` |
   | | Sampling plan | `Not applicable — all parameters are continuously monitored.` |
   | | Other elements of monitoring plan | `Monitoring responsibilities rest with the Project Developer's operations team.` |
   | 3 Crediting Period | Start date of project activity | pre-filled/disabled — carried over, no action |
   | | Project Crediting Period (start / end range) | any future date range spanning **10 years** (must both be today or later) — the real project's Fixed crediting period is 10 years from 25 Nov 2022 |
   | | Start date of crediting period (separate field below the range) | same start date as above |
   | | Expected operational lifetime of project activity | `25 years` |
   | | Type of crediting Period | `Fixed` |
   | | Duration of crediting Period | auto-calculated/disabled once the range above is set — no manual entry |
   | 4 Environmental Impacts | Analysis of Environmental Impacts | `An EIA was conducted in accordance with Mongolian environmental law; the requirement and scope were clarified with the DNA during validation (see CL06 in the real Validation Report).` |
   | | Environmental Impact Assessment | `The EIA concluded the project poses no significant risk requiring mitigation beyond standard construction practices, in line with Mongolia's procedures.` |
   | 5 Local Stakeholder Consultation | Modalities for local stakeholder consultation | `A stakeholders' meeting was held at the Bogd River Hydroelectric Power Plant LLC office in Uliastai, Zavkhan, attended by the PMU, Ministry of Energy, Altai-Uliastai Energy System engineers, local government environment officers, and the ADB/JFJCM Secretariat.` |
   | | Summary of Comments Received | `No negative comments were received; questions covered whether the PV output meets local electricity demand (5MW of Uliastai's 27MW demand) and how long emission reductions can accumulate (10-15 years, i.e. until 2032-2037).` |
   | | Consideration of Comments Received | `All questions were answered at the meeting by the JCM MRV Expert and project operator; no action or project design change was required.` |
   | 6 Approval & Authorization | Approval and Authorization | `This project has received Letter of Approval consideration from the Mongolian DNA.` |
   | 7 Appendix | Appendix 1 (Contact Info of Project Developer) | pre-filled/disabled — carried over, no action |
   | | Appendix 2 Comments (Affirmation regarding public funding) — optional | `Fully financed by a JFJCM/ADB grant.` |
   | | Appendix 3–7 Comments (methodology applicability / ex ante calc background / monitoring plan background / stakeholder comments summary / post-registration changes) and all document uploads | all optional — leave blank for a clean demo, or paste a one-line note into any you want to call out |

   Submit. Status → **PDD Submitted**.
4. **Verifier validates the PDD** — as the **verifier** (the org picked in
   step 1), open the project, click **VERIFY** next to the Project Design
   Document, step through to the end and click **VALIDATE** (first-tier
   approval; the other button is DECLINE).
5. **DNA approves the PDD** — as **root**, open the PDD from the
   project page (**VERIFY**), step through and click **APPROVE**. Open it
   from the project page rather than by URL; a directly-loaded PDD
   doesn't reach its last step. Status → **PDD Approved by DNA**.
6. **Validation Report** — as the **verifier**, submit the Validation Report —
   a 9-step wizard (Basic Information, GHG Project Description,
   Executive Summary, Validation Team, Means of Validation, Validation
   Findings, Internal Quality Control, Validation Opinion, Appendix).

   > **Real-world pacing note**: in the demo we click
   > straight from "PDD Approved by DNA" into submitting the Validation
   > Report. In MN007's real timeline this gap was not instant — the
   > real validator (Japan Quality Assurance Organization, JQA) ran an
   > on-site visit from **08–12 December 2025** and issued its report on
   > **02 April 2026**, months after PDD-stage work — a realistic
   > multi-month validation cycle, not a five-minute click-through.

   This step turned out to have far more required fields than a first
   read of the form suggests — several sections that look optional-sized
   (the CL/CAR/FAR finding grid, the per-topic finding boxes, the
   Appendix's CL/CAR/FAR record tables) are actually required even when
   there's nothing to report. MN007's real validation was **not**
   "nothing to report" — it raised **8 real Clarification Requests
   (CL01–CL08) and 1 real Corrective Action Request (CAR01)**, every one
   closed before registration. Copy-paste values:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Version number of validation report / PDD | pre-filled/disabled — carried over, no action |
   | | Scale of the project activity | `Large Scale` |
   | | Applied methodologies and standardized baselines | `MN_AM004, Version 01.0, Installation of solar photovoltaic system and battery energy storage system` |
   | | Title(s) of the Specific-case CPA(s) | `Not applicable — standalone project activity, not part of a Programme of Activities.` |
   | | Completion date | any date after PDD submission (real report completed 02/04/2026) |
   | | Date PDD was uploaded for global stakeholder consultation | today's date (must be today or later) |
   | | Estimated amount of annual average GHG emission reductions | `5,727 tCO2e/year` |
   | | UNFCCC reference number of the project activity | `Not applicable — nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.` |
   | | Location of Project Activity / Site No / Province / District / City / Community | pre-filled/disabled — carried over from PDD, no action |
   | 1 GHG Project Description | Calculation of Baseline Emission Factor | `The reference CO2 emission factor of the grid (EFgrid = 0.68 tCO2/MWh) was applied per the applied methodology, confirmed by the team as the project is connected to the national grid (AUES).` |
   | | Grid Emission Factor (value/unit/source) — optional | `0.68` / `tCO2/MWh` / `MN_AM004 default value for national-grid-connected systems` |
   | | Plant Factor | `Not disclosed in the public filing — leave the default or note "see MPS" for a clean demo.` |
   | | Annual Emission Reduction Calculation | `ERy = EGy × EFgrid, using metered net electricity generated by the solar PV system multiplied by the reference grid emission factor.` |
   | | *Baseline Emission table (one row, Location pre-filled from the PDD)* | |
   | | Project Capacity | `5000` (kWp) |
   | | Plant Factor | leave blank/N/A — not disclosed publicly |
   | | Average Energy Output (EGy) | `8422` (MWh/Year, derived from 5,727 tCO2e ÷ 0.68 tCO2/MWh) |
   | | Grid Emission Factor (EFy) | `0.68` (tCO2/MWh) |
   | | Emission Reduction (ERy) | `5727` (tCO2/Year) |
   | | Project Emission | `Negligible — BESS auxiliary electricity consumption only.` |
   | | Leakage Emission | `Zero — no leakage under MN_AM004.` |
   | | *Estimated Net Emission Reduction table (one row, Year pre-filled from the PDD)* | |
   | | Baseline / Project / Leakage Emission Reductions | `5727` / `0` / `0` |
   | | Net Emission Reductions, and all Total/Average columns below | auto-calculated/disabled — no manual entry |
   | 2 Executive Summary | Summary Description of the Project | `Installation of 5MW solar PV system and 3.6MWh battery energy storage system in Zavkhan Province — the first project in Mongolia to pair BESS with utility-scale renewable generation — is expected to reduce approximately 5,727 tCO2e annually.` |
   | 3 Validation Team (2 separate required tables, each starts with one blank row) | *Validation Team Members table* | |
   | | Role | `Team Leader` |
   | | Type of Resource | `IR` (Internal Resource) |
   | | Last name / First name | `Hashizume` / `Sachiko` |
   | | Affiliation | `Japan Quality Assurance Organization` |
   | | Involvement in (check at least one box) | check `Desk/Document Review` and `Validation Findings` |
   | | *Technical Reviewer/Approver table* | |
   | | Role | `Technical Reviewer` (the options are Technical Reviewer and Approver) |
   | | Type of Resource | `IR` (Internal Resource) |
   | | Last name / First name | `Yoshida` / `Tadashi` |
   | | Affiliation | `Japan Quality Assurance Organization` |
   | 4 Means of Validation | Desk/document review | `Desk review of the PDD and INF, followed by an on-site visit 08-12 December 2025.` |
   | | Site inspection start/end | `08 December 2025` – `12 December 2025` (real dates — pick the nearest available range) |
   | | *On-site Inspection table (one row, Site Location pre-filled)* | |
   | | Activity | `Site walkdown and verification of installed 5MW solar PV system and 3.6MWh BESS` |
   | | Date | any date within the site inspection range |
   | | Team Member | `Sachiko Hashizume` |
   | | Sampling approach | `Not applicable — the solar PV and BESS sites were both assessed in full.` |
   | | *Interviewees table (one row required)* | |
   | | Last name / First name | `Duger` / `Amartuvshin` |
   | | Affiliation | `Taishir Green Energy State-Owned JSC` |
   | | Date | any date within the site inspection range |
   | | Subject | `Project operations, O&M arrangements, and PP name change confirmation` |
   | | Team Member | `Sachiko Hashizume` |
   | | **CL/CAR/FAR finding grid — required, not optional** (20 rows × No. of CL / No. of CAR / No. of FAR = 60 number boxes) | The real validation raised **8 CLs and 1 CAR across the 20 topics**, all closed. For a clean, defensible demo: enter `1` in the CL column for topics matching the real findings — project description (CL01-03), application of methodology (CL04 + `1` in the CAR column for that same topic, CAR01), environmental impacts (CL06), and monitoring (CL05, CL07, CL08) — and `0` everywhere else. Every box must have a value; leaving any blank fails validation. |
   | 5 Validation Findings | **19 topics, 3 required boxes each** (Means of Validation / Findings / Conclusions = 57 boxes total — not just a single "Conclusions" box per topic) | `No findings; requirement fully met.` for topics with no real finding. For **Project Description**, **Application of approved methodology**, **Environmental impact assessment**, and **Monitoring** — the topics with real CL/CAR content — paste a one-line summary instead, e.g. Findings: `CL01-03 raised and closed: clarified project description, PP name change (Bogd River Hydroelectric Power Plant LLC → Taishir Green Energy State-Owned JSC), and start-date correction.` |
   | 6 Internal Quality Control | Internal quality control | `Internal technical review was conducted prior to report finalization per Japan Quality Assurance Organization's QMS procedures.` |
   | 7 Validation Opinion | Opinion | `Based on the validation performed through document review, on-site visit (08-12 December 2025), and interviews, the project conforms to the requirements of MN_AM004 and is recommended for registration. All identified clarification and corrective action requests (CL01-08, CAR01) were resolved by the project participants prior to finalization of this report.` |
   | 8 Appendix | Appendix 1 Comments | `Competence of team members is summarized in the table below.` |
   | | *Documents Reviewed table (one row required)* | |
   | | Author / Title | `JCM` / `JCM Project Design Document Form (JCM_MN_F_PDD_ver04.0)` |
   | | References to Document | `Section A-F` |
   | | Provider | `Project Developer` |
   | | *Appendix 3 — CL/CAR/FAR record tables, required even when only some findings are real* | |
   | | CL/CAR/FAR ID, Section | `CL01-08, CAR01` for the topics above; `N/A` elsewhere |
   | | CL/CAR/FAR Description | e.g. `CL02: PPs name change confirmed — Bogd River Hydroelectric Power Plant LLC → Taishir Green Energy State-Owned JSC.` for the real findings; `Not applicable — no finding of this type was raised.` elsewhere |
   | | Project Participant Response, Documentation Provided, DOE Assessment | `PPs provided the updated PDD and MoC with relevant documents; the team confirmed the new names were appropriate.` (real, for CL02) or `Not applicable` elsewhere |
   | | Date fields (4 per table: CL/CAR/FAR date, response date, DOE assessment date) | today's date or later |

7. **DNA approves the Validation Report** — as **root**, **Approve**.
   This is the real **authorisation** moment: status → **Authorised**, a
   "Letter of Authorisation" is auto-generated (stored with the project
   and served at `/documents/LETTER_OF_AUTHORISATION_<project id>.pdf` on
   the backend; the project page doesn't link to it). Call this out explicitly
   — everything before this point was proposal review; everything after
   is an active, credited project.
8. **Monitoring Report** — as the **PD**, open the project and click
   **Request Credits** to start a monitoring cycle, then submit the
   Monitoring Report — a
   7-step wizard (Basic Information, Description of Project Activity,
   Implementation, Monitoring System, Data and Parameters, Calculation
   of Emission Reductions, Appendix) — this is the first monitoring
   cycle now that the project is authorised. MN007's real first (and so
   far only) monitoring period spans **25 November 2022 – 31 July
   2025** — copy-paste values:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Title of the Project Activity / Version number of the PDD | pre-filled/disabled — carried over, no action |
   | | Completion date of this monitoring report | today's date or later |
   | | Duration of this monitoring period | `25 November 2022 – 31 July 2025` |
   | | Project Developer | pre-filled/disabled — carried over, no action |
   | | Applied methodologies and standardized baselines | pre-filled/disabled — carried over, no action |
   | | GHG reductions achieved during the monitoring period | `10,547 tCO2e` (the real, verified total) |
   | | UNFCC reference number of the project activity | pre-filled/disabled, optional — no action |
   | | Version number of this monitoring report | pre-filled/disabled — carried over, no action |
   | | Monitoring period number | `1` |
   | | Monitoring report number for this monitoring period | `1` |
   | | Host Party | pre-filled/disabled — carried over, no action |
   | | Sectoral scopes | pre-filled/disabled — carried over, no action |
   | | Projected GHG Reductions | `57,270 tCO2e (ex-ante, full 10-year crediting period)` |
   | 1 Description of Project Activity | Purpose and General Description | `This report covers monitoring of the solar PV system's electricity generation and the BESS's charge/discharge cycle over the project's first monitoring period.` |
   | | Location of Project Activity / Site No / Province / District / City, Parties Involved / Project Participants | pre-filled/disabled — carried over from PDD, no action |
   | | References to applied methodologies and standardized baselines | `MN_AM004, Version 01.0, Installation of solar photovoltaic system and battery energy storage system` |
   | | Crediting period duration (start / end date) | today's date or later / any later date spanning 10 years |
   | | Crediting period type | pre-filled/disabled — carried over, no action |
   | 2 Implementation | Description of implemented project activity | `The project has been implemented as designed with no material deviations; the PP name changed from Bogd River Hydroelectric Power Plant LLC to Taishir Green Energy State-Owned JSC, confirmed not to affect the project.` |
   | | Post-registration changes | `None.` |
   | | Temporary deviations from the registered monitoring plan, applied methodologies, standardized baselines or other methodological regulatory documents | `None — though PPs did not calculate emission reductions for 25 Nov 2022 - 30 Sep 2023 due to early monitoring-system instability.` |
   | | Corrections | `A calculation error in the reference emissions was identified and corrected during validation (see CAR01).` |
   | | Changes to the start date of the crediting period | `None.` |
   | | Inclusion of monitoring plan | `Not applicable — monitoring plan was included at registration.` |
   | | Permanent Monitoring Plan Changes | `None.` |
   | | Changes to project design | `None.` |
   | | Changes specific to afforestation or reforestation project activity | `Not applicable — solar PV/BESS project, not AFOLU.` |
   | 3 Monitoring System | Description of monitoring system | `Electricity generated by the solar PV system (EGi,pv,p), sent from the grid to the BESS for charging (ECj,pv,p), and discharged from the BESS to the grid (EDj,pv,p) is continuously monitored via calibrated electricity meters and the EMS/SCADA system.` |
   | 4 Data and Parameters | Data/Parameter / unit / source / value | `EGi,pv,p, ECj,pv,p, EDj,pv,p — Solar PV/BESS electricity flows` / `MWh/p` / `Electricity meters + EMS/SCADA` / `See real yearly breakdown below` |
   | | Description | `Quantity of electricity generated by the solar PV system, sent to and discharged from the BESS, during the monitoring period.` |
   | | Choice of Data or measurement methods and procedures | `Continuous measurement via calibrated electricity meters, data sent to the SCADA system via a data logger, read electronically (main data source) with manual self-check readings.` |
   | | Purpose of Data | `Calculation of project emission reductions.` |
   | | Comments | `Monitoring system was unstable in the earliest period; PPs chose not to calculate reductions for 25 Nov 2022 - 30 Sep 2023 as a result.` |
   | | Implementation of sampling plan | `Not applicable — full metering, no sampling required.` |
   | 5 Calculation of Emission Reductions | Baseline Emissions | `Baseline emissions = net electricity generated × reference grid emission factor (0.68 tCO2/MWh). Actual yearly reductions: 2022 (partial): 0 tCO2e · 2023: 996 tCO2e · 2024: 5,727 tCO2e · 2025 (through 31 Jul): 3,824 tCO2e.` |
   | | Upload Documents — optional | leave blank for a clean demo |
   | | Project Emissions / Leakage | `Negligible (BESS auxiliary consumption only).` / `None.` |
   | | *Estimated Emission Reduction table (one row per real vintage — enter all four if the wizard allows multiple rows, or the most recent if only one)* | |
   | | Year | `2025` |
   | | Estimated Baseline / Project / Leakage Emissions (tCO2e) | `3824` / `0` / `0` (Net auto-calculates to `3824`) |
   | | Total / Total number of crediting years / Annual average row | pre-filled/disabled — auto-calculated from the table above, no action |
   | | *Comparison of actual emission reductions with estimates in the PDD* | |
   | | Item | `Net GHG emission reductions` |
   | | Values applied in ex-ante calculation of the registered PDD | `5,727 tCO2e/year average (57,270 tCO2e over 10 years)` |
   | | Actual values reached during the monitoring period | `10,547 tCO2e (25 Nov 2022 - 31 Jul 2025, ~2.7 years)` |
   | | Remarks on difference from PDD estimate | `Lower than ex-ante annual pace, primarily because reductions were not calculated for the first ~10 months (25 Nov 2022 - 30 Sep 2023) due to monitoring-system instability during commissioning.` |
   | 6 Appendix | Appendix — optional | `Supporting Monitoring Report Sheet (MRS) calculation tables are attached.` |

9. **Verifier approves the Monitoring Report** — as the **verifier**, **Approve**.
   This unlocks Verification.
10. **Verification Report** — as the **verifier**, submit the Verification
    Report (a similarly-structured wizard: Basic Information, GHG
    Project Description, Executive Summary, Verification Team,
    Materiality, Means of Verification, Verification Findings, Internal
    Quality Control, Verification Opinion, Certification Statement,
    Appendix). Copy-paste values:

    | Step | Field | Value |
    | --- | --- | --- |
    | 0 Basic Information | Title / Scale of project activity / Version no. of monitoring report / Project Developer / Applied methodologies / Sectoral scopes (both) / Host Party / UNFCC ref no. / Monitoring period number / duration / Crediting period / Estimated GHG emission reductions | pre-filled/disabled — carried over, no action |
    | | Completion date of the verification and certification report | today's date or later (real report completed 02/04/2026) |
    | | Version number of the verification and certification report | pre-filled/disabled — carried over, no action |
    | | Certified amount of GHG emission reductions or removals for this monitoring period | `10547` (the real, publicly-issued total — must be a positive integer, 0 fails validation) |
    | 1 GHG Project Description | Project Emissions / Leakage | `Negligible (BESS auxiliary consumption only).` / `None.` |
    | | *Net emission reductions table (one row)* | pre-filled from the Monitoring Report (`2025`, `3824` / `0` / `0`); check it rather than retyping. The form rejects a total above the PDD's estimate (`5,727` with this guide's values) |
    | | Total / Total number of crediting years / Annual average row | pre-filled/disabled — auto-calculated, no action |
    | 2 Executive Summary | Executive summary | `Japan Quality Assurance Organization performed an independent verification of the monitoring report for the period 25 November 2022 - 31 July 2025, confirming net emission reductions of 10,547 tCO2e.` |
    | 3 Verification Team | *Verification Team Member table (one row)* — Role / Type of Resource / Last name / First name / Affiliation | `Team Leader` / `IR` / `Hashizume` / `Sachiko` / `Japan Quality Assurance Organization` |
    | | Involvement in (at least one checkbox required per row) | check `Desk/Document Review` and `On-site inspection` |
    | | *Technical Reviewer table (one row)* — Role / Type of Resource / Last name / First name / Affiliation | `Team Member` / `IR` / `Maki` / `Shingo` / `Japan Quality Assurance Organization` |
    | 4 Materiality | *Materiality table (one row)* — Risk that could lead to material errors / Risk Level / Justification / Response | `Monitoring data completeness/reliability` / `Low` / `Electricity meters calibrated per Mongolian national regulation (8-year interval, certificate dated 30/12/2021); PPs conservatively excluded an unstable early period rather than estimating it.` / `Reviewed calibration certificate and cross-checked monthly/daily source data during the site visit.` |
    | | Consideration of materiality | `A materiality threshold was applied; no material discrepancies were identified between reported and verified data.` |
    | 5 Means of Verification | Desk/Document Review | `Desk review of the monitoring report and supporting metering data, followed by a site visit 09-10 December 2025.` |
    | | On-site inspection duration (start / end) | `09 December 2025` / `10 December 2025` (real dates) |
    | | *On-site Inspection table (one row)* — Activity / Site location / Date / Team member | `Meter reading and calibration verification` / `Solar PV and BESS sites, Zavkhan Province` / any date in range / `Sachiko Hashizume` |
    | | *Interviewees table (one row)* — Last name / First name / Affiliation / Date / Subject / Team member | `Duger` / `Amartuvshin` / `Taishir Green Energy State-Owned JSC` / any date in range / `Monitoring and data-collection procedures` / `Sachiko Hashizume` |
    | | Sampling approach | `Not applicable — full metering data reviewed.` |
    | | CL/CAR/FAR grid (60 boxes) | every box needs a number; blank fails validation, `0` is accepted. The real verification raised exactly **1 CL** (CL01: monitoring period not clearly described in the MRS, resolved): enter `1` in the CL column for "Compliance of monitoring report form" and `0` elsewhere. |
    | | Others row label | optional — leave blank |
    | 6 Verification Findings | every `..._conclusions` box (~23 topics) | `No findings; requirement fully met.` for most topics; for "Compliance of monitoring report form" (matching the real CL01): `CL01 raised and closed: monitoring period was not clearly described in the MRS; PPs clarified the period in the resubmitted MRS.` |
    | 7 Internal Quality Control | Internal quality control | `Internal technical review completed per Japan Quality Assurance Organization's QMS procedures prior to report issuance.` |
    | 8 Verification Opinion | Verification opinion | `Based on the process and procedure conducted, Japan Quality Assurance Organization provides reasonable assurance that the emission reductions for Installation of 5MW solar PV system and 3.6MWh battery energy storage system in Zavkhan Province are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents.` (real, quoted opinion language) |
    | 9 Certification Statement | Certification statement | `Japan Quality Assurance Organization hereby certifies 10,547 tCO2e of emission reductions for the monitoring period 25 November 2022 to 31 July 2025.` |
    | 10 Appendix | Appendix 1 Comments | `Competence of team members summarized below.` |
    | | Appendix 1 Documents — optional | leave blank for a clean demo |
    | | *Documents Reviewed table (one row)* — Author / Title / Reference to the document / Provider | `Taishir Green Energy State-Owned JSC` / `Monitoring Report Sheet (MRS)` / `MRS, JCM_MN_AM004_ver01.0` / `Project Developer` |
    | | Appendix 3 (FAR ID, dates, descriptions, DOE assessment) | pre-filled/disabled or optional — no action needed for a clean demo |

11. **DNA approves the Verification Report** — the **credit-issuance
    trigger**. In this fork it needs the dual sign-off first (Custom Build,
    Phase D.1):
    1. As **root**, open the Verification Report from the project page
       (**VERIFY**), step through to the end and click **SIGN AS
       PRIMARY**. **APPROVE** stays disabled until both signatures exist.
    2. As the Ministry user (`d.narantsetseg@mecc.gov.mn`), open **Pending
       Sign-offs** and click **SIGN AS SECONDARY** on the Verification
       Issuance card.
    3. As **root** again, open the report and click **APPROVE**.

    Then go to **Credits → Credit Balance** and show the new credit block
    with its serial number. There is no separate "Issue Credits" button —
    issuance is a side effect of this approval.

    The amount issued is the verification report's net emission
    reductions for the vintages entered: with this guide's single 2025
    row, **3,824**. On a standard seed the PD's block shows **3,060** of
    them, because `scripts/seed-demo-data.sh` configures illustrative
    10%/5%/5% Reserve/Adaptation/Government withholding (§8.5.2 national
    accounts, `DEMO_GUIDE.md` Phase 7): 382, 191 and 191 go to those
    accounts. MN007's real total for the period is **10,547** (996 for
    2023, 5,727 for 2024, 3,824 for 2025; see
    https://www.jcm.go.jp/jc/projects/mn007/). Reproducing that would take
    all three vintage rows in the monitoring and verification reports,
    and a PDD estimate high enough to allow the total.

**If a live step fails**: MN007 itself is deliberately *not*
pre-seeded, so this phase is genuinely live-only — switch to narrating
the equivalent already-completed stage on one of the **5 real JCM
projects** pre-seeded by `scripts/seed-demo-data-jcm.sh` (e.g. **MN005** —
the simplest, a single monitoring period with a small, easy-to-follow
1 tCO2e credit issuance) rather than debugging live.

---

## Phase C — Credits, transfers, retirement, reporting (native) (~8-10 min)

Using the credits just issued at the end of Phase B:

1. **Credit Balance** (`Credits → Credit Balance`) — show the new block
   sitting in the PD's balance.
2. **Domestic Transfer** — as the **PD**, action menu on the credit row
   → **Transfer**, choose another Mongolian PD org (e.g. Khangai Energy
   Partners LLC from `scripts/seed-demo-data.sh`) and an amount. This
   fork adds a dual sign-off (Custom Build, Phase D.1), so the button
   reads **Request sign-off**: click it. Sign the request as **root**
   (**Pending Sign-offs → SIGN AS PRIMARY**) and as the Ministry user
   (**SIGN AS SECONDARY**), then as the PD open **Transfer** on the same
   block again. The form lists the block's sign-off requests and picks
   the signed one: its recipient and amount are filled in and locked;
   click **Transfer**. Each signed request covers one transfer. The transfer completes at once; there is
   no separate DNA approval step for a domestic transfer.
3. **Retirement** — as the **PD**, action menu → **Retire**, choose a
   type (**Cross-Border Transactions** needs a country and organisation;
   **Voluntary Cancellations** is the Custom Build type, Phase D.3),
   enter a small amount, tick the confirmation and submit. As **root**,
   go to **Credits → Retirements**, open the row's menu and **Accept**.
   The retired block's serial number changes its last letter to the use
   code (`V` for a voluntary cancellation).
4. **Reports** (`Reports`, visible only to DNA + Admin/Root) — open the
   AEF **Actions** and **Holdings** reports, export CSV/XLSX, and point
   out the transfer/retirement just performed are already reflected in
   the export.
5. **Dashboard tour** — log in as each of the three actors in turn and
   look at `Dashboard`:
   - **DNA**: registry-wide pending items (organisations and documents
     awaiting approval; retirement requests are handled on Credits →
     Retirements and don't appear here), total
     credits/projects by state, projects-by-sector, a location map — by
     now 6 real JCM Mongolia projects (the 5 seeded plus MN007, entered
     live in Phase B).
   - **PD**: the same stat categories, scoped to "your organisation
     only" — pending transfers received/initiated, own credit balance.
   - **Third-Party Verifier**: projects certified/certifiable by your
     org, credits certified by your org (the dashboard's own labels).

   This is a good closing beat: it's the one screen every actor sees
   every day, and it visibly differs per role — a concrete answer to
   "what does my day-to-day look like here."

---

## Phase D — Custom-build overlay (~10-15 min if run in full)

Everything below is a Mongolia-specific mockup built to demonstrate
feasibility of a gap the report identified — none of it is native
platform behavior. Click-through steps aren't repeated here; each
subsection is a one-line "what native gap this fills" plus a link into
`DEMO_GUIDE.md`, so the steps stay single-sourced as those mockups
evolve.

### D.1 RBAC / dual-signature **(Custom Build)**

Adds an eight-value `Designation` field on top of the native
Role/CompanyRole model, and a Primary+Secondary sign-off gate on two
irreversible actions (domestic credit transfer, verification-report DNA
approval — the two you signed in Phases B/C).
→ `DEMO_GUIDE.md`, **Phase 1**.

### D.2 Cross-border ITMO transfer + Corresponding Adjustment **(Custom Build)**

The report's single most-emphasized item: a genuine two-step
Article 6.2 cross-border credit transfer, gated by the dual-signature
mockup above plus a second, non-bypassable NDC ring-fence check. MN007
itself is a real JCM project — the JCM is an Article 6.2 bilateral
cooperative approach — making this
a natural moment to point out that the platform's cross-border
mockup generalizes the same bilateral-crediting mechanics MN007's real
Japan-side credit issuance already relies on.
→ `DEMO_GUIDE.md`, **Priority Demo** (~10 min, includes demoing the
ring-fence block live), with **Phase 2** for the design detail.

### D.3 Lifecycle expansion **(Custom Build)**

A richer post-authorisation project timeline, a Voluntary Cancellation
retirement type, a credit-block-level lifecycle status field, and a
serial-number use-code suffix — all additive on top of the native chain
from Phase B, none of it replacing existing fields.
→ `DEMO_GUIDE.md`, **Phase 3**.

### D.4 Fake external-system responders **(Custom Build)**

Simulated connectors for the external systems Mongolia doesn't have real
credentials for yet (JCM/JCMA, CAD Trust, NDC/GHG tracking, KYC
sanctions, KHUR legal-entity lookup, MRV cryptographic gateway) — each makes a real network call
to a fake responder so the connector screens are clickable rather than
static placeholders. The JCM/JCMA connector in particular is a direct
analogue of the real bilateral sync that issued MN007's actual Japan-side
credits. If short on time, the report's Executive Summary specifically
calls out the **KYC badge** and **MRV gateway verification** as worth
seeing (~1-2 min each).
→ `DEMO_GUIDE.md`, **Phase 4**.

### D.5 National registry accounts **(Custom Build)**

The §8.5.2 national account types, with Reserve, Adaptation and
Government shares withheld from each issuance and the Reserve balance
disclosed on the public homepage (§8.14.6). This is why Phase B's
issuance shows the net amount.
→ `DEMO_GUIDE.md`, **Phase 7**.

### D.6 §8.6 registration, KYC and KHUR **(Custom Build)**

Already seen in Phase A: the three required registration documents, the
admin's position, the three declarations, the KYC sanctions badge, and
the KHUR lookup that confirms the company's legal status and retrieves
its beneficial owner. For the flagged KYC case, see `DEMO_GUIDE.md`,
**Phase 4.4**.

### D.7 Authorisation chain **(Custom Build)**

The Law on Climate Change describes a three-body authorisation: NAMEM
evaluates, the Ministry of Economy and Development consents, and MECC
issues the determination. The native platform has one DNA approval. The
**Authorisation chain** page (sidebar, for Authority-designated users
such as root and the Ministry user) shows each project's position in
that three-body chain, with a button to record each body's step. It is
display-only: the steps don't drive the real authorisation, which still
happens on the validation report, and a page reload resets them.

---

## Quick reference: what's native vs. Custom Build

| Area | Native | Custom Build |
| --- | --- | --- |
| Org registration/approval, Users/Roles | ✅ | §8.6 registration fields, KYC and KHUR checks (D.6) |
| INF → PDD → Validation → Authorisation → Monitoring → Verification → Issuance | ✅ | Post-authorisation timeline rollup, serial number use-code suffix (Phase D.3) |
| Domestic credit transfer, retirement | ✅ (single DNA approval) | Dual sign-off gate (D.1), Voluntary Cancellation type (D.3) |
| Cross-border credit transfer | — | Entire flow (D.2) |
| Corresponding Adjustment / NDC ring-fence | — | Entire module (D.2) |
| National registry accounts, issuance withholding | — | Entire module (D.5) |
| Three-body authorisation chain (NAMEM → MoED → MECC) | Single DNA approval | Display-only page (D.7) |
| AEF Reports, role-differentiated Dashboards | ✅ | — |
| JCM/JCMA, CAD Trust, NDC/GHG sync, KYC, KHUR, MRV gateway | — | All fake-responder connectors (D.4) |

---

## Source data

Every real-world value in this guide (title, participants, location,
methodology, dates, emission-reduction figures, validation/verification
findings, credit totals) is drawn from JCM project MN007's actual public
filing, scraped from https://www.jcm.go.jp/jc/projects/mn007/ and saved
locally in `context/jcm-mongolia-projects/MN007/` — see that folder's
`summary.md` for a condensed fact sheet, and the original PDD/Validation
Report/Monitoring Report/Verification Report PDFs (plus `pdftotext`
extractions) for the full source text.

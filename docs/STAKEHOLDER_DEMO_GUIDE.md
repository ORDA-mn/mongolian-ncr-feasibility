# Stakeholder Demo Walkthrough — From Zero to Full Registry

A from-scratch onboarding script for viewers who have **not** read the
feasibility report and don't already know this platform. If your
audience already understands the UNDP registry and just wants the
Mongolia-specific custom-build pitch, use `DEMO_GUIDE.md` instead — it's
shorter and assumes that background.

This guide covers the **native platform** (the parts of the UNDP DPG v2.0
registry that already work out of the box, unmodified for Mongolia) end
to end, then hands off to `DEMO_GUIDE.md` for the **custom-build**
mockups (the pieces the feasibility report identified as gaps). Every
custom-build step is labeled **(Custom Build)** and links out rather than
repeating the click path, so the two guides don't drift apart as those
features evolve.

For environment setup, resetting the stack, and current credentials, see
**`README_feasibility.md`** first — this guide assumes a freshly reseeded
stack. Credentials aren't reproduced here since they change on every
reseed.

## Who's in the room — the three-actor model

Every action in this registry belongs to one of three institutional
actors. Point this out early — nearly everything that follows is just
these three actors handing a project off to one another:

| Actor | Platform role | Represents (Mongolia context) |
| --- | --- | --- |
| **DNA** (Designated National Authority) | `CompanyRole.DESIGNATED_NATIONAL_AUTHORITY` | National Agency for Meteorology and Environmental Monitoring (NAMEM) — approves organisations, approves every stage of a project, approves credit transfers/retirements, the only actor with Reports access |
| **Project Developer (PD)** | `CompanyRole.PROJECT_DEVELOPER` | The company running the carbon project (e.g. a solar plant operator) — submits all the project documents, holds and transfers/retires its own credits |
| **Independent Certifier (IC)** | `CompanyRole.INDEPENDENT_CERTIFIER` | The verification body — certifies the project design and verifies the monitoring data that triggers credit issuance |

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

## Suggested time budgets

Pick one based on how much time you have — every phase after Phase 0 can
be dropped without breaking the flow of what's left:

- **~45 min, full comprehensive**: Phase 0 + A + B + C + all of Phase D.
- **~30 min, native platform only**: Phase 0 + A + B + C. Leaves
  stakeholders understanding the whole native platform and their own
  role completely; save the custom-build pitch for a follow-up session.
- **~20 min, time-constrained**: Phase 0 (trimmed to the actor table) +
  Phase B abbreviated (do INF and one DNA approval live, narrate the rest
  of the chain on the pre-seeded Erdenet Solar project instead of
  repeating every wizard) + `DEMO_GUIDE.md`'s **Priority Demo** section
  for the custom-build headline claims.

---

## Phase 0 — Orientation (~5 min, don't skip)

1. Walk through the actor table above — who DNA/PD/IC represent, and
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

1. Open an incognito/private window (so you don't disturb your logged-in
   sessions) and go to **`/registerCompany`** — the public self-service
   registration form, open with no login required.
2. **Step 1 — Organisation Details.** Copy-paste values (pick a
   different org name/tax ID/email each run if the stack hasn't been
   reseeded since your last run-through, to avoid a duplicate-org
   error):

   | Field | Value |
   | --- | --- |
   | Name | `Tuul River Hydro LLC` |
   | Tax ID | `5010099` |
   | Registration Payment ID | `5020099` |
   | Email | `contact@tuulriverhydro.mn` |
   | Website | `tuulriverhydro.mn` (the `https://` prefix is added for you) |
   | Company Logo | required — upload any JPEG/PNG on hand, there's no real-logo requirement for the demo |
   | Role | **Project Developer** |
   | Phone Number | already defaults to the Mongolia flag/`+976` — type `8811 2233` |
   | Fax Number | optional, can leave blank |
   | Province | `Tuv` (multi-select — the dropdown is now backed by real aimags) |
   | Address | `14 Bayanzurkh Street, Zuunmod, Tuv Province, Mongolia` |
   | State Registration Certificate / Charter Document / Authorized Representative's Decision | all three required — upload any PDF/JPEG/PNG on hand, no real-document requirement for the demo (Chapter 8.6 alignment, `docs/DEVELOPMENT_LOG.md` Phase 5) |
   | Beneficial Owner Information | optional — leave blank to demo the KHUR auto-fill in step 5 below |

   Click into the Province field, select **Tuv**, then click elsewhere
   (or press Escape) to close its dropdown *before* clicking into
   Address — the two fields sit close together, and typing while the
   Province dropdown is still open lands the text in its search box
   instead and can pick up an extra unwanted aimag.

   Click **Next**.
3. **Step 2 — Organisation Admin Details.** This creates the org's first
   login:

   | Field | Value |
   | --- | --- |
   | Name | `G. Ganbaatar` |
   | Phone Number | optional — `9911 2233` if you want it filled |
   | Position / Title | `Managing Director` |
   | Email | `ganbaatar@tuulriverhydro.mn` (this becomes the org's first login — its temp password is only recoverable via the `docker logs` trick in `README_feasibility.md`, so plan to log in as this user later rather than live during the demo) |

   Check all three declaration boxes (AML/sanctions, conflict of
   interest, terms of use) — all three are required to submit (Chapter
   8.6 alignment, `docs/DEVELOPMENT_LOG.md` Phase 5).

   Click **Submit**.
4. Log in as **root** (DNA), go to **Companies** — the new org appears
   with status **Pending**.
5. Open its Company Profile and click **Approve Organisation** (a
   remarks modal appears — DNA approval is what moves a company from
   `PENDING` to `ACTIVE`; every org, PD or IC, goes through this same
   gate). Status flips to **Active**. You'll also see **KYC: Clear**
   and **KHUR: ACTIVE** badges under the company name — taxId `5010099`
   matches the fake KHUR responder's seeded record, so this is also a
   good moment to point at the **Beneficial Owner** field on the
   profile: it auto-filled from KHUR's director lookup since it was
   left blank in step 2 (Chapter 8.6 alignment, `docs/DEVELOPMENT_LOG.md` Phase 5).
   Both badges carry the **Custom Build** badge (Phase D.4 / Phase 5):
   real sanctions-screening and legal-entity-lookup calls to fake
   responders, not native platform behavior.
6. Still on **root**, go to **Users** → **Add User**, and show the
   invite form (name, email, **Role**: Root/Admin/Manager/ViewOnly,
   company). Point out that only an **Admin** (or Root) user on a
   company can submit or approve documents — Manager/ViewOnly are
   read-scoped. This is the native permission model Phase B's actors all
   operate under.

**Point to make**: registration succeeding doesn't mean the org can act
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
   to **Project List → Add Project**. In the current build this is a
   **single "Project Details" step** (not the multi-section
   Financing/Activity/Co-Benefits form described in older drafts of this
   guide — that version exists in the codebase but isn't wired up to any
   route, so don't promise stakeholders sections that won't appear).
   Copy-paste values (pick a different Title each run if the stack
   hasn't been reseeded, to avoid confusion with the pre-seeded Erdenet
   Solar project):

   | Field | Value |
   | --- | --- |
   | Title | `Tuul River Solar Power Project` |
   | Sector | `Energy` |
   | Sectoral Scope | `Energy Industries (Renewable – / Non-Renewable Sources)` |
   | Province | `Tuv` |
   | District | any option offered once Tuv is picked |
   | City/Town | any option offered once District is picked |
   | Postal/ZIP Code | any option offered |
   | Street Name and Number | `14 Bayanzurkh Street, Zuunmod` |
   | Geography of the Project | `Single Location` |
   | Current Status of Project | `Construction` |
   | Project Status Description | `Foundation and mounting structures complete; PV module installation in progress` (optional) |
   | Project Location | drop the pin anywhere near Zuunmod, Tuv on the map |
   | Project Start Date | any future date |
   | Select the independent certifiers | pick the seeded IC org (e.g. **Steppe Verification Services**), or whichever IC org you approved in Phase A |
   | Estimated Project Cost (USD) | `2500000` |
   | Brief Description of the Proposed Project | `A 15MW grid-connected solar PV project in Tuv Province generating renewable electricity to displace coal-fired grid power.` |
   | Name of the Project Developer | `Tuul River Hydro LLC` (or your Phase A org name) |
   | Email | `contact@tuulriverhydro.mn` |
   | Address | `14 Bayanzurkh Street, Zuunmod, Tuv Province, Mongolia` |
   | Telephone | `+976 8811 2233` |
   | Fax | `+976 1145 0022` (form requires a value even though it's a fax field) |
   | Website | `https://tuulriverhydro.mn` |
   | Contact Person | `G. Ganbaatar` |

   Submit. Status → **Pending**.
2. **DNA approves the INF** — as **root**, open the project, **Approve**.
   A "No Objection Letter" PDF is auto-generated. Status → **Approved**.
3. **Project Design Document (PDD)** — as the **PD**, open the project,
   start the PDD — an 8-step wizard (Basic Information, Description of
   Project Activity, Methodologies/Baselines, Crediting Period,
   Environmental Impacts, Local Stakeholder Consultation, Approval &
   Authorization, Appendix). Most identity/location fields carry over
   from the INF and are pre-filled/disabled. Copy-paste values for the
   rest, step by step:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Applied methodologies and standardized baselines | `AMS-I.D: Grid connected renewable electricity generation, Version 18` |
   | | Estimated amount of annual average GHG emission reductions | `20,498 tCO2e/year` |
   | | PDD Completion Date | any future date |
   | | Host Party | `Mongolia` |
   | 1 Description of Project Activity | Purpose and General Description | `A grid-connected 15MW solar PV facility in Tuv Province displacing coal-based grid electricity.` |
   | | Location of Project Activity / Site No | `Tuul River Solar Site 1` / `TS-01` |
   | | Technologies/Measures | `Crystalline-silicon PV modules with string inverters` |
   | | Parties Involved / Project Participants | `Mongolia` / `Tuul River Hydro LLC` |
   | | Public funding of project Activity | `No public funding has been used to develop this project.` |
   | | History of Project activity | `Project development began in 2026 following feasibility studies.` |
   | | Debundling | `This project is not a debundled component of a larger project activity.` |
   | 2 Methodologies/Baselines (this step has ~45 required fields — the form makes most of them look optional-sized, but every box below throws a validation error if left blank) | References to methodologies | `AMS-I.D., Version 18.0, UNFCCC CDM` |
   | | Applicability of methodologies | `The project meets all applicability conditions of AMS-I.D as a Greenfield grid-connected renewable power plant.` |
   | | *Gas Emissions table — Baseline Emission Source* | |
   | | Source (large text box) | `Grid electricity supplied by Mongolia's Central Energy System, calculated using the combined margin grid emission factor per AMS-I.D. Version 18.` |
   | | GHGs included | CO2 `Yes`, CH4/N2O/Other `No` |
   | | Justification — CO2 | `CO2 is the only significant GHG emitted by displaced grid electricity generation.` |
   | | Justification — CH4 | `CH4 emissions from grid generation are negligible under AMS-I.D.` |
   | | Justification — N2O | `N2O emissions from grid generation are negligible under AMS-I.D.` |
   | | Justification — Other | `No other GHGs are relevant to this source category.` |
   | | *Gas Emissions table — Project Emission Source* | |
   | | Source (large text box) | `Solar PV electricity generation, which produces zero direct GHG emissions during operation.` |
   | | GHGs included | CO2/CH4/N2O/Other all `No` |
   | | Justification — CO2/CH4/N2O/Other (4 boxes) | `Solar PV generation produces no direct [CO2 / CH4 / N2O / other] emissions.` (swap the gas name into each box) |
   | | Description of baseline scenario | `Continued grid electricity supply from Mongolia's predominantly coal-fired national grid.` |
   | | Demonstration of additionality | `Barrier analysis under AMS-I.D. shows unsubsidized solar PV is not yet financially attractive versus coal-fired grid electricity.` |
   | | Estimation of emission reductions | `ERy = BEy − PEy − LEy, where BEy is grid electricity displaced (MWh) × the combined margin grid emission factor, PEy = 0 (no fossil fuel use on site), and LEy = 0 (no leakage under AMS-I.D.).` |
   | | Explanation of methodological choices | `AMS-I.D. Version 18 was selected as it directly applies to grid-connected renewable electricity generation below the applicable capacity threshold; the combined-margin approach is standard practice for Mongolia's national grid.` |
   | | *Data and parameters fixed ex ante (one row required)* | |
   | | Data/Parameter | `EFgrid,CM,y` |
   | | Data Unit | `tCO2/MWh` |
   | | Description | `Combined margin CO2 emission factor for the Mongolian national grid` |
   | | Data Source | `Ministry of Energy, Mongolia` |
   | | Choice of Data/Measurement Methods | `Obtained from the most recent grid emission factor calculation published by Mongolia's Ministry of Energy` |
   | | Value(s) Applied | `0.8541` |
   | | Purpose of Data | `Calculation of baseline emissions` |
   | | Comments | `Value to be updated annually if a more recent grid emission factor is published.` |
   | | Ex ante calculation | `Ex ante annual emission reductions estimated at 20,498 tCO2e based on 24,000 MWh/year generation at a grid emission factor of 0.8541 tCO2/MWh.` |
   | | *Estimated net GHG emission reductions table (one year row required — Net/Total/Average columns are disabled and auto-fill once you enter this row, no action needed there)* | |
   | | Year | `2027` |
   | | Estimated Baseline Emissions (tCO2e) | `20498` |
   | | Estimated Project Emissions (tCO2e) | `0` |
   | | Estimated Leakage Emissions (tCO2e) | `0` |
   | | Monitoring Plan (large text box) | `Continuous monitoring via SCADA of net electricity delivered to the grid, cross-checked monthly against revenue-grade meter readings and reconciled quarterly with the grid operator.` |
   | | *Data and parameters monitored (one row required)* | |
   | | Data/Parameter | `EGy` |
   | | Data Unit | `MWh/year` |
   | | Description | `Net electricity supplied to the grid by the project in year y` |
   | | Data Source | `Revenue-grade meter readings at the grid connection point` |
   | | Choice of Data/Measurement Methods | `Continuous measurement via calibrated revenue meter, recorded via SCADA` |
   | | Frequency of Monitoring/Recording | `Continuous, aggregated monthly` |
   | | Value(s) Applied | `24,000 MWh/year (estimated)` |
   | | Monitoring Equipment | `Revenue-grade bi-directional energy meter, IEC 62053-22 Class 0.2S` |
   | | QA/QC Procedures | `Annual meter calibration per national metrology standards; cross-checked against inverter-level generation data` |
   | | Purpose of Data | `Calculation of project emission reductions` |
   | | Calculation Method | `Meter readings aggregated monthly and summed annually to determine EGy` |
   | | Comments | `No adjustments required outside standard calibration tolerances` |
   | | Sampling plan | `Not applicable — all parameters are continuously monitored via SCADA.` |
   | | Other elements of monitoring plan | `Monitoring responsibilities rest with the Project Developer's operations team; data retained for at least two years after the end of the crediting period.` |
   | 3 Crediting Period | Start date of project activity | pre-filled/disabled — carried over, no action |
   | | Project Crediting Period (start / end range) | `2027-01-01` / `2046-12-31` (must both be today or later) |
   | | Start date of crediting period (separate field below the range) | `2027-01-01` |
   | | Expected operational lifetime of project activity | `20 years` |
   | | Type of crediting Period | `Fixed` |
   | | Duration of crediting Period | auto-calculated/disabled once the range above is set — no manual entry |
   | 4 Environmental Impacts | Analysis of Environmental Impacts | `An EIA was conducted in 2026 in accordance with Mongolian environmental law; no significant adverse impacts identified.` |
   | | Environmental Impact Assessment | `The EIA concluded the project poses no significant risk to local ecosystems, water resources, or air quality, and no mitigation measures beyond standard construction practices are required.` |
   | 5 Local Stakeholder Consultation | Modalities for local stakeholder consultation | `A public consultation meeting was held in Zuunmod with local government and community representatives.` |
   | | Summary of Comments Received | `No objections were raised; community members expressed support for local job creation.` |
   | | Consideration of Comments Received | `All comments received were supportive; no changes to project design were requested or required.` |
   | 6 Approval & Authorization | Approval and Authorization | `This project has received Letter of Approval consideration from the Mongolian DNA.` |
   | 7 Appendix | Appendix 1 (Contact Info of Project Developer) | pre-filled/disabled — carried over, no action |
   | | Appendix 2 Comments (Affirmation regarding public funding) — optional | `No public funding was used.` |
   | | Appendix 3–7 Comments (methodology applicability / ex ante calc background / monitoring plan background / stakeholder comments summary / post-registration changes) and all document uploads | all optional — leave blank for a clean demo, or paste a one-line note into any you want to call out |

   Submit. Status → **PDD Submitted**.
4. **IC approves the PDD** — as the **IC** (the org picked in step 1),
   open the project, **Approve** the PDD (first-tier approval).
5. **DNA approves the PDD** — as **root**, second-tier approval on the
   same PDD. Status → **PDD Approved by DNA**.
6. **Validation Report** — as the **IC**, submit the Validation Report —
   a 9-step wizard (Basic Information, GHG Project Description,
   Executive Summary, Validation Team, Means of Validation, Validation
   Findings, Internal Quality Control, Validation Opinion, Appendix).

   > **Real-world pacing note for stakeholders**: in the demo we click
   > straight from "PDD Approved by DNA" into submitting the Validation
   > Report. In a real project this gap is not instant — a ~30-day local
   > stakeholder consultation typically has to run its course first, then
   > the validator (desk review, site visit scheduling, resolving any
   > CAR/CL/FAR findings with the PD, final opinion) usually takes
   > **3–6 months** for a straightforward project on an established
   > methodology, longer for first-time methodologies or slow CAR
   > turnaround. Worth saying out loud so stakeholders don't walk away
   > thinking real validation happens in five minutes.

   This step turned out to have far more required fields than a first
   read of the form suggests — several sections that look optional-sized
   (the CL/CAR/FAR finding grid, the per-topic finding boxes, the
   Appendix's CL/CAR/FAR record tables) are actually required even when
   there's nothing to report, so treat every row below as mandatory
   unless marked otherwise. Copy-paste values:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Version number of validation report / PDD | pre-filled/disabled — carried over, no action |
   | | Scale of the project activity | `Large Scale` |
   | | Applied methodologies and standardized baselines | `AMS-I.D., Version 18.0, UNFCCC CDM` |
   | | Title(s) of the Specific-case CPA(s) | `Not applicable — standalone project activity, not part of a Programme of Activities.` |
   | | Completion date | any date after PDD submission |
   | | Date PDD was uploaded for global stakeholder consultation | today's date (must be today or later) |
   | | Estimated amount of annual average GHG emission reductions | `20,498 tCO2e/year` |
   | | UNFCCC reference number of the project activity | `Not applicable — nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.` |
   | | Location of Project Activity / Site No / Province / District / City / Community | pre-filled/disabled — carried over from PDD, no action |
   | 1 GHG Project Description | Calculation of Baseline Emission Factor | `The combined-margin grid emission factor for Mongolia's national grid was applied.` |
   | | Grid Emission Factor (value/unit/source) — optional | `0.8541` / `tCO2/MWh` / `Ministry of Energy, Mongolia (2026)` |
   | | Plant Factor | `Estimated at 22%, consistent with typical utility-scale solar PV capacity factors in Mongolia's climate.` |
   | | Annual Emission Reduction Calculation | `ERy = EGy × EFgrid,CM,y, using metered net electricity supplied to the grid multiplied by the combined margin grid emission factor.` |
   | | *Baseline Emission table (one row, Location pre-filled from the PDD)* | |
   | | Project Capacity | `15000` (kWp) |
   | | Plant Factor | `22` (%) |
   | | Average Energy Output (EGy) | `24000` (MWh/Year) |
   | | Grid Emission Factor (EFy) | `0.8541` (tCO2/MWh) |
   | | Emission Reduction (ERy) | `20498` (tCO2/Year) |
   | | Project Emission | `Zero — solar PV generation produces no direct project emissions.` |
   | | Leakage Emission | `Zero — no leakage under AMS-I.D.` |
   | | *Estimated Net Emission Reduction table (one row, Year pre-filled from the PDD)* | |
   | | Baseline / Project / Leakage Emission Reductions | `20498` / `0` / `0` |
   | | Net Emission Reductions, and all Total/Average columns below | auto-calculated/disabled — no manual entry |
   | 2 Executive Summary | Summary Description of the Project | `Tuul River Solar Power is a 15MW grid-connected solar PV plant in Tuv Province, expected to reduce ~20,498 tCO2e annually.` |
   | 3 Validation Team (2 separate required tables, each starts with one blank row) | *Validation Team Members table* | |
   | | Role | `Team Leader` |
   | | Type of Resource | `IR` (Internal Resource) |
   | | Last name / First name | `Tuya` / `G.` |
   | | Affiliation | `Steppe Verification Services` |
   | | Involvement in (check at least one box) | check `Desk/Document Review` and `Validation Findings` |
   | | *Technical Reviewer/Approver table* | |
   | | Role | `Technical Reviewer` |
   | | Type of Resource | `IR` (Internal Resource) |
   | | Last name / First name | `Bold` / `D.` |
   | | Affiliation | `Steppe Verification Services` |
   | 4 Means of Validation | Desk/document review | `Desk review of the PDD and INF was conducted remotely.` |
   | | Site inspection start/end | pick any 1-2 day range |
   | | *On-site Inspection table (one row, Site Location pre-filled)* | |
   | | Activity | `Site walkdown and verification of installed PV capacity` |
   | | Date | any date within the site inspection range |
   | | Team Member | `G. Tuya` |
   | | Sampling approach | `Not applicable — a single project site was assessed in full.` |
   | | *Interviewees table (one row required)* | |
   | | Last name / First name | `Ganbaatar` / `G.` |
   | | Affiliation | `Tuul River Hydro LLC` |
   | | Date | any date within the site inspection range |
   | | Subject | `Project operations and O&M arrangements` |
   | | Team Member | `G. Tuya` |
   | | **CL/CAR/FAR finding grid — required, not optional** (20 rows × No. of CL / No. of CAR / No. of FAR = 60 number boxes) | type `0` into every box — leaving any blank fails validation; the 3 Total boxes auto-calculate |
   | 5 Validation Findings | **19 topics, 3 required boxes each** (Means of Validation / Findings / Conclusions = 57 boxes total — not just a single "Conclusions" box per topic) | `No findings; requirement fully met.` (paste into every box) |
   | 6 Internal Quality Control | Internal quality control | `Internal technical review was conducted prior to report finalization per Steppe Verification Services' QMS procedures.` |
   | 7 Validation Opinion | Opinion | `Based on the validation performed, the project conforms to the requirements of the applied methodology and is recommended for registration.` |
   | 8 Appendix | Appendix 1 Comments | `Competence of team members is summarized in the table below.` |
   | | *Documents Reviewed table (one row required)* | |
   | | Author / Title | `IPCC` / `2006 IPCC Guidelines for National Greenhouse Gas Inventories` |
   | | References to Document | `Vol. 2, Ch. 2` |
   | | Provider | `Project Developer` |
   | | *Appendix 3 — CL/CAR/FAR record tables, required even though the finding grid above is all zeros* | |
   | | CL/CAR/FAR ID, Section | `N/A` |
   | | CL/CAR/FAR Description | `No clarification/corrective/forward action requests were raised during this validation.` |
   | | Project Participant Response, Documentation Provided, DOE Assessment | `Not applicable — no finding of this type was raised.` |
   | | Date fields (4 per table: CL/CAR/FAR date, response date, DOE assessment date) | today's date or later |

7. **DNA approves the Validation Report** — as **root**, **Approve**.
   This is the real **authorisation** moment: status → **Authorised**, a
   "Letter of Authorisation" is auto-generated. Call this out explicitly
   — everything before this point was proposal review; everything after
   is an active, credited project.
8. **Monitoring Report** — as the **PD**, submit a Monitoring Report — a
   7-step wizard (Basic Information, Description of Project Activity,
   Implementation, Monitoring System, Data and Parameters, Calculation
   of Emission Reductions, Appendix) — this is the first monitoring
   cycle now that the project is authorised. Copy-paste values:

   | Step | Field | Value |
   | --- | --- | --- |
   | 0 Basic Information | Title of the Project Activity / Version number of the PDD | pre-filled/disabled — carried over, no action |
   | | Completion date of this monitoring report | today's date or later |
   | | Duration of this monitoring period | `1 January 2027 – 31 December 2027` |
   | | Project Developer | pre-filled/disabled — carried over, no action |
   | | Applied methodologies and standardized baselines | pre-filled/disabled — carried over, no action |
   | | GHG reductions achieved during the monitoring period | `18,448 tCO2e` |
   | | UNFCC reference number of the project activity | pre-filled/disabled, optional — no action |
   | | Version number of this monitoring report | pre-filled/disabled — carried over, no action |
   | | Monitoring period number | `1` |
   | | Monitoring report number for this monitoring period | `1` |
   | | Host Party | pre-filled/disabled — carried over, no action |
   | | Sectoral scopes | pre-filled/disabled — carried over, no action |
   | | Projected GHG Reductions | `20,498 tCO2e` |
   | 1 Description of Project Activity | Purpose and General Description | `This report covers monitoring of net electricity delivered to the grid during the first monitoring period.` |
   | | Location of Project Activity / Site No / Province / District / City, Parties Involved / Project Participants | pre-filled/disabled — carried over from PDD, no action |
   | | References to applied methodologies and standardized baselines | `AMS-I.D., Version 18.0, UNFCCC CDM` |
   | | Crediting period duration (start / end date) | today's date or later / any later date |
   | | Crediting period type | pre-filled/disabled — carried over, no action |
   | 2 Implementation | Description of implemented project activity | `The project has been implemented as designed with no material deviations.` |
   | | Post-registration changes | `None.` |
   | | Temporary deviations from the registered monitoring plan, applied methodologies, standardized baselines or other methodological regulatory documents | `None.` |
   | | Corrections | `None.` |
   | | Changes to the start date of the crediting period | `None.` |
   | | Inclusion of monitoring plan | `Not applicable — monitoring plan was included at registration.` |
   | | Permanent Monitoring Plan Changes | `None.` |
   | | Changes to project design | `None.` |
   | | Changes specific to afforestation or reforestation project activity | `Not applicable — solar PV generation project, not AFOLU.` |
   | 3 Monitoring System | Description of monitoring system | `Net electricity delivered to the grid is continuously metered via a calibrated revenue-grade meter, with monthly recording and quarterly QA/QC checks.` |
   | 4 Data and Parameters | Data/Parameter / unit / source / value | `EGy — Net electricity delivered to the grid` / `MWh` / `On-site revenue meter readings` / `24,000` |
   | | Description | `Net electricity delivered to the grid by the project during the monitoring period.` |
   | | Choice of Data or measurement methods and procedures | `Continuous metering via a calibrated revenue-grade meter at the point of interconnection, read monthly and cross-checked quarterly.` |
   | | Purpose of Data | `Calculation of baseline and project emissions.` |
   | | Comments | `No deviations from the monitoring plan's data collection procedure.` |
   | | Implementation of sampling plan | `Not applicable — full metering, no sampling required.` |
   | 5 Calculation of Emission Reductions | Baseline Emissions | `Baseline emissions = grid emission factor × net electricity generated = 0.8541 × 24,000 = 20,498 tCO2e.` |
   | | Upload Documents — optional | leave blank for a clean demo |
   | | Project Emissions / Leakage | `Zero, per AMS-I.D.` / `None.` |
   | | *Estimated Emission Reduction table (one row)* | |
   | | Year | `2027` |
   | | Estimated Baseline / Project / Leakage Emissions (tCO2e) | `20498` / `0` / `0` (Net auto-calculates to `20498` — matches the yearly reductions row below once totals roll up) |
   | | Yearly reductions row (vintage / net) | `2027-01-01` / `4500` — **matches the value the seeded Erdenet Solar project uses**, so it's known-good |
   | | Total / Total number of crediting years / Annual average row | pre-filled/disabled — auto-calculated from the table above, no action |
   | | *Comparison of actual emission reductions with estimates in the PDD* | |
   | | Item | `Net GHG emission reductions` |
   | | Values applied in ex-ante calculation of the registered PDD | `20,498 tCO2e` |
   | | Actual values reached during the monitoring period | `18,448 tCO2e` |
   | | Remarks on difference from PDD estimate | `Actual generation was slightly lower than ex-ante estimate due to a shorter-than-planned commissioning ramp-up.` |
   | 6 Appendix | Appendix — optional | `Supporting calculation spreadsheets are attached.` |

9. **IC approves the Monitoring Report** — as the **IC**, **Approve**.
   This unlocks Verification.
10. **Verification Report** — as the **IC**, submit the Verification
    Report (a similarly-structured wizard: Basic Information, GHG
    Project Description, Executive Summary, Verification Team,
    Materiality, Means of Verification, Verification Findings, Internal
    Quality Control, Verification Opinion, Certification Statement,
    Appendix). Copy-paste values:

    | Step | Field | Value |
    | --- | --- | --- |
    | 0 Basic Information | Title / Scale of project activity / Version no. of monitoring report / Project Developer / Applied methodologies / Sectoral scopes (both) / Host Party / UNFCC ref no. / Monitoring period number / duration / Crediting period / Estimated GHG emission reductions | pre-filled/disabled — carried over, no action |
    | | Completion date of the verification and certification report | today's date or later |
    | | Version number of the verification and certification report | pre-filled/disabled — carried over, no action |
    | | Certified amount of GHG emission reductions or removals for this monitoring period | `4500` (must be a positive integer — 0 fails validation) |
    | 1 GHG Project Description | Project Emissions / Leakage | `Zero, per AMS-I.D.` / `None.` |
    | | *Net emission reductions table (one row)* | |
    | | Year | `2027` |
    | | Baseline / Project / Leakage Emissions (tCO2e) | `20498` / `0` / `0` (Net auto-calculates) |
    | | Net emission reductions row (vintage / net) | `2027-01-01` / `4500` — matches the Monitoring Report figure |
    | | Total / Total number of crediting years / Annual average row | pre-filled/disabled — auto-calculated, no action |
    | 2 Executive Summary | Executive summary | `Steppe Verification Services performed an independent verification of the monitoring report for the period 1 January – 31 December 2027, confirming net emission reductions of 18,448 tCO2e.` |
    | 3 Verification Team | *Verification Team Member table (one row)* — Role / Type of Resource / Last name / First name / Affiliation | `Team Leader` / `IR` / `Tuya` / `G.` / `Steppe Verification Services` |
    | | Involvement in (at least one checkbox required per row) | check `Desk/Document Review` and `On-site inspection` |
    | | *Technical Reviewer table (one row)* — Role / Type of Resource / Last name / First name / Affiliation | `Verifier` / `IR` / `Munkhbat` / `S.` / `Steppe Verification Services` |
    | 4 Materiality | *Materiality table (one row)* — Risk that could lead to material errors / Risk Level / Justification / Response | `Metering data inaccuracy` / `Low` / `Revenue-grade meter is calibrated and cross-checked quarterly` / `No additional sampling required` |
    | | Consideration of materiality | `A materiality threshold of 5% was applied; no material discrepancies were identified between reported and verified data.` |
    | 5 Means of Verification | Desk/Document Review | `Desk review of the monitoring report and supporting metering data, followed by a site visit.` |
    | | On-site inspection duration (start / end) | today's date or later / any later date |
    | | *On-site Inspection table (one row)* — Activity / Site location / Date / Team member | `Meter reading verification` / `Erdenet Solar Power plant site` / today's date or later / `G. Tuya` |
    | | *Interviewees table (one row)* — Last name / First name / Affiliation / Date / Subject / Team member | `Bat-Erdene` / `B.` / `Erdenet Solar LLC` / today's date or later / `Monitoring procedures` / `S. Munkhbat` |
    | | Sampling approach | `Not applicable — full metering data reviewed.` |
    | | CL/CAR/FAR grid (60 boxes) | **every box must be a positive integer ≥ 1** — 0 or blank fails validation (a form bug: the guide previously said "leave blank," but the field validator rejects both 0 and empty). Enter `1` in every box for a clean demo, or flag this for a fix before a live demo. |
    | | Others row label | optional — leave blank |
    | 6 Verification Findings | every `..._conclusions` box (~23 topics) | `No findings; requirement fully met.` (paste into every box) |
    | 7 Internal Quality Control | Internal quality control | `Internal technical review completed per Steppe Verification Services' QMS procedures prior to report issuance.` |
    | 8 Verification Opinion | Verification opinion | `Confirms net GHG emission reductions of 18,448 tCO2e, in conformance with the registered PDD and applied methodology.` |
    | 9 Certification Statement | Certification statement | `Steppe Verification Services hereby certifies 18,448 tCO2e of emission reductions for the monitoring period 1 January – 31 December 2027.` |
    | 10 Appendix | Appendix 1 Comments | `Competence of team members summarized below.` |
    | | Appendix 1 Documents — optional | leave blank for a clean demo |
    | | *Documents Reviewed table (one row)* — Author / Title / Reference to the document / Provider | `Erdenet Solar LLC` / `Monitoring Report v1` / `Monitoring Report, Section 3` / `Erdenet Solar LLC` |
    | | Appendix 3 (FAR ID, dates, descriptions, DOE assessment) | pre-filled/disabled or optional — no action needed for a clean demo |

11. **DNA approves the Verification Report** — as **root**, **Approve**.
    This is the **credit-issuance trigger**: go straight to
    **Credits → Credit Balance** and show the new credit block with its
    serial number. Point out explicitly: there is no separate "Issue
    Credits" button anywhere in the platform — issuance is a side effect
    of this one DNA approval. By default the block shows the full
    verified amount — if a Reserve/Adaptation withholding percentage has
    been configured (§8.5.2 national accounts, see `DEMO_GUIDE.md` Phase
    7), the participant's block instead shows the **net** amount, with the
    withheld share visible under **Credits → National Accounts**.

**Live-risk mitigation**: the pre-seeded Erdenet Solar project
(`scripts/seed-demo-data.sh`) has already completed this exact 11-step
chain. If a live step fails, or you want to skip ahead without redoing
prior steps, switch to narrating the equivalent already-completed stage
on the seeded project instead of debugging live in front of stakeholders.

---

## Phase C — Credits, transfers, retirement, reporting (native) (~8-10 min)

Using the credits just issued at the end of Phase B:

1. **Credit Balance** (`Credits → Credit Balance`) — show the new block
   sitting in the PD's balance.
2. **Domestic Transfer** — as the **PD**, action menu on the credit row
   → **Transfer**, send some to another Mongolian PD org. As **root**
   (DNA), approve it. This is the native single-approval baseline — flag
   explicitly that a **dual-signature** requirement on top of this same
   action is a Custom Build (Phase D.1), not demoed twice here.
3. **Retirement** — as the **PD**, action menu → **Retire**, retire a
   small amount. As **root**, approve. Note: the native retirement type
   is compliance retirement; a second **Voluntary Cancellation** type is
   a Custom Build (Phase D.3).
4. **Reports** (`Reports`, visible only to DNA + Admin/Root) — open the
   AEF **Actions** and **Holdings** reports, export CSV/XLSX, and point
   out the transfer/retirement just performed are already reflected in
   the export.
5. **Dashboard tour** — log in as each of the three actors in turn and
   look at `Dashboard`:
   - **DNA**: registry-wide pending items (projects awaiting
     authorisation, pending verifications, pending retirements), total
     credits/projects by state, projects-by-sector, a location map.
   - **PD**: the same stat categories, scoped to "your organisation
     only" — pending transfers received/initiated, own credit balance.
   - **IC**: projects certified/uncertified by your org, credits
     certified by your org.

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
irreversible actions (credit transfer, verification-report DNA
approval — the same two you just saw single-approved in Phases B/C).
→ `DEMO_GUIDE.md`, **Phase 1**.

### D.2 Cross-border ITMO transfer + Corresponding Adjustment **(Custom Build)**

The report's single most-emphasized item: a genuine two-step
Article 6.2 cross-border credit transfer, gated by the dual-signature
mockup above plus a second, non-bypassable NDC ring-fence check. This is
also the fastest way to show stakeholders the report's headline claim in
one continuous flow.
→ `DEMO_GUIDE.md`, **Priority Demo** (condensed, ~10 min, recommended if
short on time) or the full **Phase 2** (more depth, includes demoing the
ring-fence block live).

### D.3 Lifecycle expansion **(Custom Build)**

A richer post-authorisation project timeline, a Voluntary Cancellation
retirement type, a credit-block-level lifecycle status field, and a
serial-number use-code suffix — all additive on top of the native chain
from Phase B, none of it replacing existing fields.
→ `DEMO_GUIDE.md`, **Phase 3**.

### D.4 Fake external-system responders **(Custom Build)**

Simulated connectors for the external systems Mongolia doesn't have real
credentials for yet (JCM/JCMA, CAD Trust, NDC/GHG tracking, KYC
sanctions, MRV cryptographic gateway) — each makes a real network call
to a fake responder so the connector screens are clickable rather than
static placeholders. If short on time, the report's Executive Summary
specifically calls out the **KYC badge** and **MRV gateway verification**
as worth seeing (~1-2 min each).
→ `DEMO_GUIDE.md`, **Phase 4**.

---

## Quick reference: what's native vs. Custom Build

| Area | Native | Custom Build |
| --- | --- | --- |
| Org registration/approval, Users/Roles | ✅ | — |
| INF → PDD → Validation → Authorisation → Monitoring → Verification → Issuance | ✅ | Post-authorisation timeline rollup, serial number use-code suffix (Phase D.3) |
| Domestic credit transfer, retirement | ✅ (single DNA approval) | Dual sign-off gate (D.1), Voluntary Cancellation type (D.3) |
| Cross-border credit transfer | — | Entire flow (D.2) |
| Corresponding Adjustment / NDC ring-fence | — | Entire module (D.2) |
| AEF Reports, role-differentiated Dashboards | ✅ | — |
| JCM/JCMA, CAD Trust, NDC/GHG sync, KYC, MRV gateway | — | All fake-responder connectors (D.4) |

# JCM Mongolia projects — scraped data cache

Local cache of all 7 Mongolia-hosted Joint Crediting Mechanism (JCM)
projects, scraped from Japan's public JCM registry
(https://www.jcm.go.jp/jc/mn-projects/) on 2026-08-05. Each project's PDF/
XLSX documents and page content are saved here so none of it needs
re-scraping for future work.

This is pure reference material — mirrors of public government filings.
It's not consumed by the app at runtime and isn't linked from any seed
script; it exists purely so real project data can be looked up or reused
without hitting the network again.

## How this data is used

- **MN001–MN006** (the 6 older, already-established projects) feed
  `scripts/seed-demo-data-jcm.sh`, which seeds each of them into the
  registry as real DB projects via the `documentManagement` API. Built
  progressively — **MN005** first (it's the simplest: a single monitoring
  period, one small credit issuance), then the rest.
- **MN007** (the newest project, registered 25 Jun 2026) is *not* seeded
  into the DB — it's used only as the real-data worked example in
  `docs/STAKEHOLDER_DEMO_GUIDE_JCM.md`.

## Projects

| Ref | Title | Methodology | Registered | Monitoring periods | Notes |
| --- | --- | --- | --- | --- | --- |
| MN001 | Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project | MN_AM002 | 30 Jun 15 | 3 | |
| MN002 | Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project | MN_AM002 | 30 Jun 15 | 3 | |
| MN003 | Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb | MN_AM003 | 26 May 17 | 3 | Has a Post-registration changes tab |
| MN004 | 10MW Solar Power Project in Darkhan City | MN_AM003 | 26 May 17 | 3 | |
| MN005 | A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia | MN_AM001 | 16 Nov 17 | **1** | Simplest project — used as the seed-script proof of concept |
| MN006 | Introduction of 15MW Solar Power System near New Airport | (see PDD) | 02 Jun 23 | 2 | |
| MN007 | Installation of 5MW solar PV system and 3.6MWh battery energy storage system in Zavkhan Province | MN_AM004 | 25 Jun 26 | 1 (single, long period) | Not seeded — feeds docs/STAKEHOLDER_DEMO_GUIDE_JCM.md only |

Each project has its own subfolder (`MN001/` ... `MN007/`) containing:

- `summary.md` — General + Issuance tab content as scraped (participants,
  location, methodology, dates, emission-reduction figures, issuance
  amounts per monitoring period) plus the list of linked documents.
- The project's linked source documents (PDD, monitoring plan, MoC,
  registration request form, validation/monitoring/verification reports,
  and any supporting documentation) — filenames vary per project/vintage.
- A `.txt` extraction alongside every source document, so future reads don't
  need poppler installed or network access — `pdftotext -layout` for PDFs, and
  `MN007/extract-xlsx.py` for the `.xlsx` monitoring plans (see below). **Caveat**: a few
  older documents (e.g. MN005's MoC, Registration Request, Validation
  Report, and one supporting doc) are scanned images with no embedded
  text layer — their `.txt` file will be empty. That's a genuine
  limitation of those source PDFs, not a scraping failure; OCR would be
  needed to recover their text.

## The Issuance tab in `summary.md` is NOT data — use `issuance.md`

Each project's `summary.md` captured the Issuance tab as **unresolved template
placeholders**: literal `notified_amount_credits_japan_01`,
`serial_number_japan_02`, `date_issuance_host_01`, and
`monitoring_fromdate - monitoring_todate`. The page renders a fixed number of
period slots and fills them from inline
`updateContent_FIELD('value','NN')` calls near the end of the document; the
2026-08-05 scrape saved the surrounding template and not the calls. MN005's
summary therefore shows **30** issuance blocks for a project with **one**
monitoring period.

`resolve-issuance.py` parses those calls properly and writes `issuance.md` per
project. A period counts as real only if it carries a monitoring window, so the
period count falls out of the data rather than being assumed:

| Ref | Periods | Issued totals |
| --- | --- | --- |
| MN001 | 3 | 118 · 50 · 139 |
| MN002 | 3 | 208 · 107 · 322 |
| MN003 | 3 | 35,419 · 8,880 · 59,770 |
| MN004 | 3 | 44,817 · 8,947 · 52,858 |
| MN005 | 1 | 1 |
| MN006 | 2 | 30,312 · 90,865 |
| MN007 | 1 | 10,547 |

**The page's period numbering is NOT chronological.** MN001's period 01 runs
20 Sep 16 – 15 May 18 while period **02** runs 20 Sep 15 – 15 May 16 — the
earliest period carries the second index. Reading the indices as an order gets a
project's history backwards. `scripts/seed-demo-data-jcm.sh` already handles
this correctly (MN001's first cycle is 2015-09-20 → 2016-05-15 for 50 tCO2e,
i.e. source period 02); preserve that if the seed is ever regenerated.
Re-verified 2026-08-18: **MN004 has the same scrambling** — its earliest
window (01 Jan – 31 Jul 2017, 8,947) carries page index **02**, and the
second window (01 Aug 2017 – 31 Dec 2020, 44,817) carries index **01**.
MN005 has a single period, and **MN006's indices happen to be chronological**.
The seed orders all three correctly.

**Audited against the seed on 2026-08-17 and the seeded figures are correct** —
every one of those totals appears in `scripts/seed-demo-data-jcm.sh`, the first
period inline and the rest in its post-authorisation repeat cycles. The seed was
built from the PDFs, not from the broken cache. So the JCM secretariat's
"information about JCM projects is still not correct" is **not** about the
emission-reduction or credit figures; the substantive errors found were the
authorisation status (all seven seeded as AUTHORISED, see below) and the coal
project.

**Second audit, 2026-08-18 (MN004-MN006), after extracting the `.xlsx`.** The
*credit* figures above survive re-checking: every issuance total reconciles to
the sub-period sums in the monitoring reports, and each is paired with the
right monitoring window. But the seed's *supporting* parameters do not. See
`MN004/fact-check.md`, `MN005/fact-check.md` and `MN006/fact-check.md` for the
per-figure tables. The two findings that generalise:

- **The grid emission factor was wrong on every solar project.** At the time
  of the audit the seed applied `EFgrid = 0.9464 tCO2/MWh` (MN003, MN004 and
  MN006). Every MN004 and MN006 source document — the monitoring-plan
  spreadsheet, the PDD and every monitoring report — states
  **0.797 tCO2/MWh**, and `0.9464` appears in no source document. MN003 fails
  the same check (see below). **The seed has since been corrected to 0.797**
  (`grep -c 0.9464 scripts/seed-demo-data-jcm.sh` returns 0).
- **Electricity figures derived by back-division were consequently wrong too.**
  The seed computed MWh as tCO2 / 0.9464. MN004: seeded 11,857 and 9,455 MWh
  vs. real 14,079.052 (ex-ante, spreadsheet) and 11,227 (metered, MR). MN006:
  seeded 19,485 and 32,032 MWh vs. real 23,135 and 38,033. The `.xlsx` is the
  document that settles it. **Corrected in the seed** to the source values.

Also found: MN004's **validator was Japan Management Association**, not
LRQA (LRQA validated MN005 and verified MN004's first two periods only), and
MN004's third verification was by **KBS Certification Services Ltd**, not LRQA.
**Not yet corrected:** the seed still reuses MN005's LRQA organisation as
MN004's validator and verifier, and its header comment still says LRQA
"validated both projects".

## What is actually cached, and what is missing

Checked 2026-08-18. Every project has its PDD, its monitoring-plan `.xlsx`, its
MoC, and its monitoring and verification reports — the `.xlsx` is the file type
the UNDP team flagged as a data reference, and we hold it for all seven.

| | PDD | XLSX | Validation | MR | Verification | MoC | Reg. Req. |
| --- | --- | --- | --- | --- | --- | --- | --- |
| MN001 | ✓ | ✓ | ✓ | 3 | 3 | ✓ | ✓ |
| MN002 | ✓ | ✓ | ✓ | 3 | 3 | ✓ | ✓ |
| MN003 | ✓ | ✓ | ✓ | 3 | 3 | ✓ | ✓ |
| MN004 | ✓ | ✓ | ✓ | 3 | 3 | ✓ | ✓ |
| MN005 | ✓ | ✓ | ✓ | 1 | 1 | ✓ | ✓ |
| MN006 | ✓ | ✓ | ✓ | 2 | 2 | ✓ | ✓ |
| MN007 | ✓ | ✓ | ✓ | 1 | 1 | ✓ | ✓ |

**Corrected 2026-08-18 — the MN001–MN003 gaps were not real.** The table above
previously showed no validation report for MN001–MN003, no registration request
for MN001–MN002, and one monitoring report too few for MN001/MN002. All of that
was a cataloguing error, now fixed:

- **Validation reports are published for all three.** MN003's
  (`JCM_MN_F_Val_Rep_MN003.pdf`) and MN001's/MN002's
  (`validation_file_MN00N.pdf`) have been fetched. MN003's extracts cleanly;
  MN001's and MN002's are scanned images.
- **Registration requests for MN001/MN002 were already cached** as
  `registration_file_MN00N.pdf` — the project page labels them "Registration
  request form". They are scanned images with empty `.txt`, which is why nobody
  recognised them.
- **The "missing" monitoring reports were already cached too**, as
  `MN001_MR.pdf` and `MN002_MR.pdf` — the first monitoring period of each. Their
  filenames carry no dates, hence the miscount. Three MRs each, matching three
  Vrf Reps and three periods.
- Also newly fetched: `MN003/JCM_MN003_SDCR_20180601_20201231.pdf`, a
  Sustainable Development Contribution Report linked from the project page and
  never cached. Extracts cleanly.

There is no known unpublished document for MN001–MN003.

**Fifteen PDFs are scanned images with no text layer**, so their `.txt` is empty
and `grep` will not find anything in them. Three are MN007's, which matters
because MN007 is the worked example in `docs/STAKEHOLDER_DEMO_GUIDE_JCM.md`:

- `MN001/validation_file_MN001.pdf`
- `MN001/registration_file_MN001.pdf`
- `MN001/moc_file_public_MN001.pdf`
- `MN002/validation_file_MN002.pdf`
- `MN002/registration_file_MN002.pdf`
- `MN002/moc_file_public_MN002.pdf`
- `MN003/JCM_MN_F_Reg_Req_MN003.pdf`
- `MN003/JCM_MN003_MoC.pdf`
- `MN006/JCM_MN006_Vrf_Rep_20190706-20201231.pdf` (no `.txt` exists at all
  for this one, not even an empty one)
- `MN006/JCM_MN006_MoC_24062025.pdf`
- `MN006/JCM_MN006_Reg_Req.pdf`
- `MN006/JCM_MN006_Val_Rep.pdf`
- `MN007/JCM_MN007_F_Reg_Req_ver01.0.pdf`
- `MN007/JCM_MN007_MoC.pdf`
- `MN007/JCM_MN007_SDIP.pdf`

MN007's PDD, validation report and monitoring report all extract cleanly, so
every figure that worked example uses is verifiable from text. OCR would be needed only to
read the registration request, the MoC or the sustainable-development report.

## Monitoring plans are spreadsheets, and the arithmetic is in the formulas

The monitoring plan is an `.xlsx`, not a PDF, so `pdftotext` does not reach it
and it sat unextracted. It is the most load-bearing document of the set: the
Monitoring Plan Sheet carries the ex-ante parameter values, the monitoring
option and data source for every parameter, the monitoring structure (who is
responsible for what), and the emission-reduction formula itself — as live
Excel formulas rather than as printed prose. Reading only the rendered values
loses the formula, which is the part that shows *how* a figure was reached.

`MN007/extract-xlsx.py` dumps every cell of a workbook, values and formulas
both, and `MN007/JCM_MN007_MPS.txt` is its output for MN007:

    python3 extract-xlsx.py JCM_MN007_MPS.xlsx > JCM_MN007_MPS.txt

On 2026-08-18 the same extractor was run over MN004's, MN005's and MN006's
workbooks, producing `MN004/JCM_MN004_MP.txt`, `MN005/JCM_MN005_MP.txt` and
`MN006/JCM_MN006_MPS.txt`. MN006 has **one** `.xlsx`, not two. MN001-MN003 were
extracted the same day to `MN001/JCM_MN001_MP.txt`, `MN002/JCM_MN002_MP.txt`
and `MN003/JCM_MN003_MP.txt`; all seven workbooks are now dumped.

Notable contents of `JCM_MN007_MPS.xlsx`, none of which appear in MN007's PDD:

- **`MPS(input_separate)_Option2`** publishes the ex-ante parameter values
  directly — `EGpv,p` 8,899, `ECj,pv,p` 1,311.6, `EDj,pv,p` 834.9,
  `ECj,AC,p` 0 MWh/p, `EFgrid` 0.68 tCO2/MWh. Net PV-derived electricity is
  therefore **8,422.30 MWh/year**, published rather than derived.
- **`MPS(calc_process)`** holds the reference-emissions formula as cell G12,
  `(EGpv,p − ECj,pv,p + EDj,pv,p) × EFgrid`, giving ERp = 5,727.164 tCO2/p,
  and PEp as G14 = 0.
- **`MPS(input)` Table 1** gives the monitoring option, data source,
  measurement procedure and frequency per parameter — Option C (actual
  measurement), measured data, daily monitoring, SCADA via data logger with a
  manual reading for self-check.
- **`MSS`** (Monitoring Structure Sheet) assigns MRV responsibility to the
  **PMU in the Ministry of Energy of Mongolia**, with the operator checking
  daily data, and requires data be archived electronically for **two years
  after the final issuance of credits**.
- The `MRS` sheets in the published workbook are the blank report template.
  The filled-in MRS values live in the monitoring report PDF instead.

## MN001–MN003 fact-check (2026-08-18)

Every `.xlsx` monitoring plan is now extracted — `MN00N/JCM_MN00N_MP.txt`,
produced with `MN007/extract-xlsx.py`, same naming as MN007. Per-project
findings are in `MN001/fact-check.md`, `MN002/fact-check.md` and
`MN003/fact-check.md`. Headlines:

- **All nine issued totals reconcile exactly.** Each monitoring report sums its
  own sub-periods to the issued figure, for all three periods of all three
  projects — MN001 50/118/139, MN002 107/208/322, MN003 8,880/35,419/59,770.
  The seed's chronological reordering (source period 02 → 01 → 03) is correct
  for MN002 and MN003 as well as MN001, and every amount is paired with the
  right monitoring window.
- **MN001 is no longer seeded** (commit 6ea1942a6), so its fact-check is
  documentary only.
- **MN003's grid emission factor was wrong in the seed** (since corrected).
  It said 0.9464 tCO2/MWh; every source — `MPS(input_separate)` C7,
  `MPS(calc_process)` G9, the PDD, all three monitoring reports — says
  **0.797**. Two derived MWh figures (12,694 MWh/year ex-ante, 9,388 MWh for
  period 1) were wrong for the same reason; the real values, 15,068.6 and
  11,144 MWh, are now in the seed.
- **MN003's monitoring frequency was wrong in the seed** (since corrected).
  Seeded as "Continuous"; the MP says **Monthly**, read manually by an
  operator, with a monthly double-check by the facility manager.
- **Verifiers change between periods, and the seed does not.** MN002 was
  verified by National Renewable Energy Center for period 1 and by **Low Carbon
  Technology Center (LCTC)** for periods 2 and 3. MN003 was verified by Japan
  Management Association for periods 1–2 and by **KBS Certification Services
  Ltd.** for period 3. The registry's "Name of TPE" field names the *validating*
  TPE, which is why it looks constant. **Not yet corrected in the seed.**
- **MN002's seeded additionality text described MN001's boiler** — CARBOROBOT
  C300 instead of EKOEFEKT 600 — contradicting its own `technologies` field.
  Since corrected.
- **MN003's participant list dropped Everyday Farm LLC**, which the PDD and
  the registry both name alongside Bridge LLC. Since corrected.
- **MN003 was validated as a 2.1MW plant** and registered as 12.7MW; that is
  what its Post-registration changes tab is for. (MN001 and MN002 have that tab
  too, contrary to the project table above.)
- **Nothing in MN001–MN003 mentions Article 6, ITMOs, corresponding adjustment,
  the Paris Agreement, or authorisation** — same as MN007. Every "authorised"
  in these filings is a signatory or Mongolia's State Authorized Inspection
  Entity sealing a heatmeter.

The audits themselves edited nothing in `scripts/`. Most seed-script findings
above were corrected afterwards in `scripts/seed-demo-data-jcm.sh` (grid
emission factor, derived MWh figures, MN003 monitoring frequency and
participants, MN002 additionality text). Still open: per-period verifier
changes (MN002, MN003, MN004) and MN004's validator.

## How this was scraped

The site (`jcm.go.jp/jc/projects/mn00N/`) is a jQuery-tabbed page whose
General/Issuance/Post-registration-changes tab content is all rendered
server-side into the initial HTML response — including the Issuance tab,
whose values arrive as a series of inline
`<script>updateContent_FIELD('value','01')</script>` calls near the end of
the page rather than in the visible table markup. A plain `curl` of the
page plus a small regex parser (extracting `updateContent_*` calls and
`href="…/wp-content/uploads/…"` document links) recovers everything
without needing a browser at all — no login, no CAPTCHA, no per-request
rate limiting encountered.

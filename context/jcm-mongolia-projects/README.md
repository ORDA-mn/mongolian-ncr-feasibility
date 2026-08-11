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
- A `.txt` extraction (`pdftotext -layout`) alongside every PDF, so future
  reads don't need poppler installed or network access. **Caveat**: a few
  older documents (e.g. MN005's MoC, Registration Request, Validation
  Report, and one supporting doc) are scanned images with no embedded
  text layer — their `.txt` file will be empty. That's a genuine
  limitation of those source PDFs, not a scraping failure; OCR would be
  needed to recover their text.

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

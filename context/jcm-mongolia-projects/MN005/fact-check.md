# MN005 — fact-check of seeded data against primary sources

Audited 2026-08-18 against `JCM_MN005_PDD.txt`,
`JCM_MN005_MR_20171202_20181231.txt`,
`JCM_MN005_Vrf_Rep_20171202_20181231.txt`, `JCM_MN005_Supporting_Doc_2.txt`
and the newly extracted `JCM_MN005_MP.txt` (monitoring-plan spreadsheet).

Target: the MN005 block of `scripts/seed-demo-data-jcm.sh` (lines ~186–987).
Read-only for this audit.

## Does the spreadsheet recover what the scanned PDFs lost? — No.

MN005's MoC, Registration Request, Validation Report and Supporting Doc 1 are
scanned images with no text layer. `JCM_MN005_MP.xlsx` is the **monitoring
plan**, so it does not overlap with any of them: it carries nothing about the
Modalities of Communication, nothing about the registration request, and no
validation findings. The gap those four PDFs leave is still open, and OCR is
still the only way to close it.

What the spreadsheet *does* add, none of which is in the PDD:

- `MPS(calc_process)` — the full formula chain as live cells:
  G16 `LOSSPJ,L,y` = `=G17-G18` (sent minus received); G13 `LOSSRF,L,y` =
  `=G16*G8/G9` (project loss scaled by the resistance ratio
  RdcRF,L / RdcPJ,L); G12 `REy` = `=G13*G10`; G15 `PEy` = `=G16*G10`;
  G6 `ERy` = `=G12-G15`. This is the whole methodology in five cells.
- Ex-ante parameter values published rather than derived: `EL,send,y`
  **98,303 MWh/y**, `EL,receive,y` **98,112 MWh/y**, `EFGrid,y`
  **1.1054 tCO2/MWh**, RdcRF,L 0.0718 Ω/km, RdcPJ,L 0.0640 Ω/km.
  These give REy 236.863, PEy 211.131, ERy 25.7316, and
  `MPS(input)` B20 `=ROUNDDOWN('MPS(calc_process)'!G6, 0)` = **25 tCO2/y**,
  which is the PDD C.3 row for 2018.
- **Meter serial numbers and calibration dates**: Product No. 140311542
  (sending end) and 140311545 (receiving end), both calibrated 2017/2/13,
  accuracy class 0.5 (±0.5%). Three-phase four-wire meters on the secondary
  side of instrument transformers, time-synchronised at both ends.
- `MSS` — the monitoring structure (see "provenance" below).
- The `MRS` sheets in the published workbook are the **blank template**
  (all zeros); the filled-in values live in the monitoring report PDF.

## Confirmed / contradicted / silent

| Seeded field | Seeded value | Source | Verdict |
| --- | --- | --- | --- |
| Title | A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia | PDD A.1 | **Confirmed** |
| Methodology | MN_AM001, Version 01.0 | PDD B.1; MPS(input) K1 (`JCM_MN_AM001_ver01.0`) | **Confirmed** |
| Host participant | National Power Transmission Grid SOSC (NPTG) | PDD A.4 | **Confirmed** |
| Japan participant | Hitachi, Ltd. | PDD A.4 | **Confirmed** |
| Coordinates 43.1073,106.7694 | | PDD A.3 sending end at NOT substation: 43°06'26.4"N 106°46'10.0"E = 43.10733, 106.76944 | **Confirmed** |
| District Khanbogd / city "New Oyu Tolgoi substation" | | PDD A.3: Khanbogd county, Ömnögovi | **Confirmed but incomplete** — the line spans **three** counties (Khanbogd 74 km, Manlai 48 km, Mandakh 37.4 km) over 159.4 km, and the receiving end is the Tsagaan Suvarga substation at 43°52'46.5"N 108°20'27.5"E. The seed records a single site. |
| Technology: LL-ACSR/SA low-loss conductors, first introduction in Mongolia | | PDD A.2, A.6, B.2 criterion 2 | **Confirmed** |
| NEDO demonstration-programme financing | | PDD A.6 | **Confirmed** |
| Project start 01/10/2017, lifetime 14 years | | PDD A.5 | **Confirmed** |
| Ex-ante table: all 14 vintage rows (2017 12 / 2018 25 / 2019 93 / 2020–2024 441 / 2025–2029 685 / 2030 779) | | PDD C.3, row for row | **Confirmed** |
| Totals 60,208 / 53,669 / 0 / 6,539 | | PDD C.3 total row | **Confirmed** |
| avgProjectEmissionReductions 3833 | | 53,669 ÷ 14 = 3,833.5, which rounds to 3,834 | **Contradicted (trivial)** — truncated rather than rounded; avgBaseline 4301 and avgNet 467 are correctly rounded |
| `dataAndParametersExAnte` RdcPJ,L 0.0640 Ω/km, RdcRF,L 0.0718 Ω/km, IEC 60468 | | MPS(input) E15/E16/G16; PDD B.2 | **Confirmed** |
| `monitoringValueApplied` "568.2 MWh/y sent, 557.1 MWh/y received in the 2018 monitoring period" | | MR Table 1, sub-period 1/1/2018–31/12/2018: EL,send,y **568.2**, EL,receive,y **557.1** | **Confirmed** |
| Monitoring equipment: three-phase four-wire meter, 0.5% accuracy, annual calibration | | MPS(input) I8/I9; MR | **Confirmed** |
| Stakeholder meeting 19/04/2017 at Mongolyn Alt Corporation; MoE / MET / MAK attending; ownership, wind, comparison-standard questions | | PDD E.1, E.2 | **Confirmed** |
| EIA "conducted for the transmission line route in Omnogovi and Dornogovi provinces" | | PDD D (legal requirement YES); `JCM_MN005_Supporting_Doc_2.txt` is the Mongolian-language detailed EIA for the 159.4 km Oyu Tolgoi – Tsagaan Suvarga line | **Confirmed** |
| PDD versionNumber 2, completionDate 20/07/2017 | | PDD revision history: Ver 1.0 31/05/2017, **Ver 2.0 20/07/2017** | **Confirmed** |
| Validation completion 2017-10-31 (seed comments it as a "completeness check date (proxy)") | | Validation report is scanned; no text confirms this. | **Silent** (acknowledged proxy) |
| Validation CL/CAR/FAR grid all zero | | Validation report is scanned. The verification report by the same TPE gives a Positive/Unqualified opinion with no CAR or CL remaining, which is consistent but is not the same document. | **Silent** (assumption, flagged as such in the seed) |
| IC / TPE = Lloyd's Register Quality Assurance Limited | | Vrf Rep A.1: "Lloyd's Register Quality Assurance Limited (LRQA)" | **Confirmed** |
| Monitoring 02/12/2017 – 31/12/2018 | | Vrf Rep A.1 | **Confirmed** |
| Monitoring-report completion 14/02/2019 | | Vrf Rep A.1 "Date of completion of the monitoring report 14/02/2019" | **Confirmed** |
| Verification completion 20/02/2019 | | Vrf Rep A.1 "Date of completion of this report 20/02/2019" | **Confirmed** |
| Issuance: 1 tCO2e; vintage row baseline 12 / project 11 / net 1 | | MR calc sheets: sub-period 1 (2/12–31/12/2017) REy 1.1, PEy 1.0, ERy 0.1 → 0; sub-period 2 (2018) REy 10.7, PEy 9.5, ERy 1.2 → 1. Totals 11.8 ≈ 12, 10.5 ≈ 11, 1.3 → **1**. | **Confirmed** |
| `estimatedProjectCost` 5000000 | | No source states project cost. | **Silent** (invented) |

Period count: **1**, matching `issuance.md`, and the amount is paired with the
correct window (02 Dec 2017 – 31 Dec 2018, serial
`JCM-MN-005-02-01-MN-0003664`, issued 17 May 2019). The
not-chronological-index problem does not arise with a single period.

## Worth knowing: the ex-ante estimate missed by 25×

The plan assumed the line would carry **98,303 MWh/y**; it actually carried
**568.2 MWh/y** in 2018 — 0.6% of forecast. The ex-ante grid factor was
1.1054 tCO2/MWh; the value actually applied was **0.86 tCO2/MWh**. The PDD
projected 25 tCO2e for 2018; **1** was issued. This is the cleanest example in
the whole set of a registered, validated, verified project whose real
performance is three orders of magnitude below its own published forecast —
and the registry still issued the credit, correctly, because the MRV chain
ran on measured data rather than on the estimate.

## Monitoring provenance

`MSS` names three roles:

- **Project Manager** — project planning, implementation, monitoring results
  and reporting.
- **Project Engineer** — "appointed to be in charge of the monitoring
  procedure (data collection and storage) … checking monitoring data, and
  analysing data and calculating GHG emission reductions". This is the MRV
  owner, and it sits inside NPTG (the Mongolian host), not with the Japanese
  partner.
- **Operators** — "monitoring data will be sent by email from monitoring
  equipment automatically. Also monitoring data will be downloaded and
  exported to a **USB memory** at the project substations as appropriate.
  The person in charge will send the USB memory to Project Engineer."

That last line is the most quotable provenance detail in the corpus: a
national carbon credit whose underlying data reaches the calculation by
someone carrying a USB stick out of a substation in the Gobi.

Note also Vrf Rep A.1: the **project participant contracting the TPE is
Hitachi, Ltd.** — the Japanese partner pays the verifier, not the Mongolian
host.

## Article 6 / ITMOs / corresponding adjustment

**Nothing**, same as MN004, MN006 and MN007. The only adjacent concept is
Vrf Rep §C.5, "Assessment of avoidance of double registration", discharged by
a declaration letter that the project is not registered under another
international climate mitigation mechanism.

## Source-document discrepancy (not a seed error)

The PDD A.2 describes "a new **single-circuit** transmission line spanning
159.4 km"; the Mongolian EIA (`JCM_MN005_Supporting_Doc_2.txt`) titles the
same asset a 220 kV **double-circuit** ("хос хэлхээт") 159.4 km line. Flagged
for the record; it does not affect any seeded figure.

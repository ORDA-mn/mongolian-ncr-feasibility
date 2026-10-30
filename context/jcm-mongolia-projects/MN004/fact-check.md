# MN004 — fact-check of seeded data against primary sources

Audited 2026-08-18 against `JCM_MN_F_PDD_MN004.txt`, the three monitoring
reports, the three verification reports, `JCM_MN_F_Val_Rep_MN004.txt` and the
newly extracted `JCM_MN004_MP.txt` (monitoring-plan spreadsheet).

Target of the audit: the MN004 block of `scripts/seed-demo-data-jcm.sh`
(lines ~3119–4214) plus its repeat cycles (~6890 and ~7288). That script is
**read-only for this audit** — nothing below has been changed there.

> **Status since the audit:** the grid emission factor (now 0.797) and the derived
> MWh figures have since been corrected in the seed. The validator (JMA, not
> LRQA) and the third-period verifier (KBS) are not yet reflected. The tables
> below record the seed as audited.

## The spreadsheet settles the arithmetic

`JCM_MN004_MP.xlsx` (extracted to `JCM_MN004_MP.txt`) publishes what the PDD
only implies:

- `MPS(input)` B8 — `EGi,p` ex-ante = **14,079.052 MWh/p**, sourced from
  `MPS(input_separate)` B7 rather than printed in the PDD.
- `MPS(calc_process)` G9 — `EFRE,grid` = **0.797 tCO2/MWh** (and G10,
  `EFRE,cap` = 0.533 for captive diesel, unused here).
- `MPS(calc_process)` G12 — `REp` as a live formula,
  `=SUMPRODUCT('MPS(input_separate)'!B7:B106,'MPS(input_separate)'!C7:C106)`
  = 11,221.004444 tCO2/p; G14 `PEp` = 0; G6 `ERp` = G12 − G14.
- `MPS(input)` B17 — `=ROUNDDOWN('MPS(calc_process)'!G6, 0)` = **11,221**,
  which is the PDD C.3 annual figure.

14,079.052 × 0.797 = 11,221.0. The chain closes.

## Confirmed / contradicted / silent

| Seeded field | Seeded value | Source | Verdict |
| --- | --- | --- | --- |
| Project title | 10MW Solar Power Project in Darkhan City | PDD A.1 | **Confirmed** |
| Methodology | MN_AM003, Version 2.0 | PDD B.1; MPS(input) K1 (`JCM_MN_AM003_ver02.0`) | **Confirmed** |
| Host participant | Solar Power International LLC | PDD A.4 | **Confirmed** |
| Japan participant | Sharp Corporation | PDD A.4 | **Confirmed** |
| Province / city | Darkhan-Uul / Darkhan City | PDD A.3 | **Confirmed** |
| Coordinates 49.4020,105.9449 | | PDD A.3 (N49°24'07.24" E105°56'41.78" = 49.40201, 105.94494) | **Confirmed** |
| District "Darkhan" | | PDD names no district. Stakeholder list (PDD E.1) includes "Khongor District Governor's office", hinting the site is in Khongor. | **Silent** (unsupported, possibly wrong) |
| Technology: Sharp ND-AF310 c-Si modules, IEC 61215/61730-1/61730-2, meter + pyranometer | | PDD A.2, B.2 criteria 2 and 3 | **Confirmed** |
| Public funding: MOEJ JCM Model Projects | | PDD A.6 | **Confirmed** |
| Project start 01/01/2017 | | PDD A.5 | **Confirmed** |
| Ex-ante 11,221 tCO2e/yr; 157,094 total over 14 yrs (2017–2030) | | PDD C.3 (14 rows, total 157,094); MPS(input) B17 | **Confirmed** |
| Operational lifetime | seed crediting end 2030-12-31 | PDD A.5 says **17 years**, but PDD C.3 tabulates only 2017–2030 (14 years). The seed follows C.3. | **Confirmed against C.3; PDD internally inconsistent** |
| `dataAndParametersExAnte.valueApplied` = **"0.9464"** (EFgrid) | | Every MN004 document says **0.797 tCO2/MWh** — MPS(calc_process) G9, MPS(input) G13, and all three monitoring reports. `0.9464` appears nowhere in MN004's sources. | **CONTRADICTED** |
| `monitoringValueApplied` = "Approximately **11,857** MWh/year (based on ex-ante estimate)" | | 11,221 ÷ 0.9464 = 11,856.9 — i.e. back-divided by the wrong EF. Real ex-ante `EGi,p` = **14,079.052 MWh/p** (MPS(input) B8). | **CONTRADICTED** |
| `dp_valueApplied` = "Approximately **9,455** MWh (first monitoring period, derived from the 8,947 tCO2e reduction and grid emission factor)" | | 8,947 ÷ 0.9464 = 9,453.6. Metered value in `JCM_MN004_MR_20170101_20170731.txt` (Table 1, row EGi,p) is **11,227 MWh**. | **CONTRADICTED** |
| PDD versionNumber 1, completionDate 2017-05-15 | | PDD revision history: v01.0 08/02/2017, v02.0 28/02/2017, **v03.0 13/03/2017**. Validation report completed 29 March 2017, so a 15 May PDD could not be the validated one. | **CONTRADICTED** |
| Validator / IC = Lloyd's Register Quality Assurance Limited | | `JCM_MN_F_Val_Rep_MN004.txt` A.1: TPE is **Japan Management Association (JMA)**, report completed 29 March 2017. LRQA validated MN005, not MN004. The seed header comment "reuses MN005's IC org … same real TPE validated both projects" is wrong. | **CONTRADICTED** |
| Cycle 3 verifier = LRQA | | `JCM_MN004_Vrf_Rep_20210101_20241231.txt` A.1: TPE is **TPE-MN-010 KBS Certification Services Ltd**, report 09/03/2026. | **CONTRADICTED** |
| Cycle 1 & 2 verifier = LRQA | | Vrf Rep 20170101_20170731 (LRQA, 03/10/2017) and 20170801_20201231 (LRQA, 14/02/2022) | **Confirmed** |
| `estimatedProjectCost` 12000000 | | No source document states project cost. | **Silent** (invented) |

## Monitoring periods and amounts — all three confirmed, ordering correct

The JCM page's period **index is not chronological** for MN004, exactly as for
MN001. The seed orders them chronologically, which is right.

| Chronological order | Window | Amount | JCM page period index (`issuance.md`) | Arithmetic from the monitoring report |
| --- | --- | --- | --- | --- |
| 1st | 01 Jan 2017 – 31 Jul 2017 | **8,947** | **02** | MR_20170101_20170731: EGi,p 11,227 MWh × 0.797 → ERp 8,947.64643 → ROUNDDOWN 8,947 |
| 2nd | 01 Aug 2017 – 31 Dec 2020 | **44,817** | **01** | MR_20170801_20201231, four sub-periods: 4,846 + 13,427 + 13,853 + 12,691 = 44,817 |
| 3rd | 01 Jan 2021 – 31 Dec 2024 | **52,858** | **03** | MR_20210101_20241231, four sub-periods: 12,635 + 13,557 + 13,212 + 13,454 = 52,858 |

Every amount is paired with the correct window in the seed, and every total
reconciles to the sub-period sums in the monitoring reports. **Confirmed.**

## Monitoring provenance

- `MSS` (Monitoring Structure Sheet) has only two roles: **Business Officer**
  ("responsible for project planning, implementation, monitoring results and
  reporting") and **Operator** ("checking the data electronically transmitted
  and recorded via SCADA system or based on manual recording when electronic
  recording is not available"). No ministry, no PMU, no named MRV owner — a
  thinner structure than MN006 or MN007.
- `MPS(input)` I8: AC output of the inverters is metered; the reading is taken
  from an electricity meter via SCADA, **monthly recording**, Option C
  (actual measurement). The meter "is certified for the assurance of
  electricity measurements by the relevant Mongolian government department".
- The monitoring method changed mid-project: MR1/MR2 use Option C with SCADA;
  **MR3 (2021–2024) switches to "Option B/C" with a data logger**, and adds
  "the electricity meter is replaced or calibrated at an interval following
  the regulations". The seed does not record this change.

## Article 6 / ITMOs / corresponding adjustment

**Nothing.** Same as MN007. No occurrence of "Article 6", "ITMO",
"corresponding adjustment", "authorisation" (in the Paris sense) or "Paris
Agreement" anywhere in MN004's extractable documents. The only related concept
is §C.5 of each verification report, "Assessment of avoidance of double
registration", satisfied by a declaration letter that the project is not
registered under any other international climate mitigation mechanism —
a self-declaration, not a registry-level adjustment.

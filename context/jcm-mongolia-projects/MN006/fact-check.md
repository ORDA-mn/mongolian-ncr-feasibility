# MN006 — fact-check of seeded data against primary sources

Audited 2026-08-18 against `JCM_MN006_PDD.txt`, both monitoring reports,
`JCM_MN006_Vrf_Rep_2021010_20241231.txt` and the newly extracted
`JCM_MN006_MPS.txt` (monitoring-plan spreadsheet).

Target: the MN006 block of `scripts/seed-demo-data-jcm.sh` (lines ~4218–5291)
plus its cycle 2 (~7686). Read-only for this audit.

**MN006 has one `.xlsx`, not two.** `JCM_MN006_MPS.xlsx` is the only
spreadsheet on the project page (`summary.md` document list confirms it), and
it is now extracted to `JCM_MN006_MPS.txt`.

> **Status since the audit:** the grid emission factor (now 0.797) and the derived
> MWh figures have since been corrected in the seed. The tables below record
> the seed as audited.

## The spreadsheet settles the arithmetic

- `MPS(input)` B8 — `EGi,p` ex-ante = **23,135 MWh/p**.
- `MPS(calc_process)` G9 — `EFRE,grid` = **0.797 tCO2/MWh**.
- `MPS(calc_process)` G12 — `REp` as a live formula,
  `=SUMPRODUCT('MPS(input_separate)'!B7:B106,'MPS(input_separate)'!C7:C106)`
  = 18,438.595; G14 `PEp` = 0; G6 `ERp` = G12 − G14.
- `MPS(input)` B17 — `=ROUNDDOWN(...)` = **18,438**, the PDD C.3 annual row.

23,135 × 0.797 = 18,438.6. The chain closes.

## Confirmed / contradicted / silent

| Seeded field | Seeded value | Source | Verdict |
| --- | --- | --- | --- |
| Title | Introduction of 15MW Solar Power System near New Airport | PDD A.1 | **Confirmed** |
| Methodology | MN_AM003, Version 2.0 | PDD B.1; MPS(input) K1 (`JCM_MN_AM003_ver02.0`) | **Confirmed** |
| Host participant | Tenuun Gerel Construction LLC | PDD A.4 | **Confirmed** |
| Japan participant | Sharp Energy Solutions Corporation | PDD A.4 | **Confirmed** |
| Province Tuv / district Sergelen / city "Khushigiin Khundii, 4th bag" | | PDD A.3: Töv Province / Sergelen District; Khushigiin Khundii / 4th bag | **Confirmed** |
| Coordinates 47.6211,106.7233 | | PDD A.3 (N47°37'16" E106°43'24" = 47.62111, 106.72333) | **Confirmed** |
| Technology: Sharp ND-AF320 c-Si modules, IEC 61215/61730-1/61730-2, meter + pyranometer | | PDD A.2, B.2 criteria 2 and 3 | **Confirmed** |
| Public funding: MOEJ JCM Model Projects | | PDD A.6 | **Confirmed** |
| Project start 06/07/2019 | | PDD A.5 | **Confirmed** |
| `operationalLifetime` "17 years" | | PDD A.5 | **Confirmed** |
| Ex-ante 210,933 tCO2e total over 12 years (2019–2030), 8,115 in 2019 then 18,438.5/yr | | PDD C.3 (12 rows, total 210,933) | **Confirmed** |
| `estimatedAvgGHG…` 17,578 tCO2e/yr | | 210,933 ÷ 12 = 17,577.75 → 17,578 | **Confirmed** |
| `dataAndParametersExAnte.valueApplied` = **"0.9464"** (EFgrid) | | Every MN006 document says **0.797 tCO2/MWh** — MPS(calc_process) G9, MPS(input) G13, and both monitoring reports. `0.9464` appears nowhere in MN006's sources. | **CONTRADICTED** |
| `monitoringValueApplied` = "Approximately **19,485** MWh/year (based on ex-ante estimate)" | | 18,438 ÷ 0.9464 = 19,482 — back-divided by the wrong EF. Real ex-ante `EGi,p` = **23,135 MWh/p** (MPS(input) B8). | **CONTRADICTED** |
| `dp_valueApplied` = "Approximately **32,032** MWh (first monitoring period, derived from the 30,312 tCO2e reduction and grid emission factor)" | | 30,312 ÷ 0.9464 = 32,029. Metered values in `JCM_MN006_MR_20190706-20201231.txt`: 13,487 + 24,546 = **38,033 MWh**. | **CONTRADICTED** |
| PDD versionNumber 1, completionDate 2019-05-01 | | PDD revision history: v01.0 15/11/2018, **v02.0 26/02/2021** ("Updated the C.3. Estimated emissions reductions in each year"); initial registration by the Joint Committee 02/06/2023. Neither version is dated 2019-05-01. | **CONTRADICTED** |
| IC / TPE = Japan Management Association | | `JCM_MN006_Vrf_Rep_2021010_20241231.txt` A.1: TPE is **Japan Management Association (JMA)**, report 4 March 2026, monitoring-report completion 30 January 2026 | **Confirmed for period 2** |
| Period 1 verifier = JMA | | `JCM_MN006_Vrf_Rep_20190706-20201231.pdf` is a **scanned image with no text layer** and has no `.txt` at all. Cannot be confirmed. | **Silent** |
| Validator = JMA | | `JCM_MN006_Val_Rep.pdf` is likewise effectively non-extractable (`.txt` is 19 bytes). | **Silent** |
| Stakeholder consultation 2 October 2018 | | PDD E.1 | **Confirmed** |
| `estimatedProjectCost` | | No source states project cost. | **Silent** (invented) |

## Monitoring periods and amounts — both confirmed

Unlike MN004 (and MN001), MN006's JCM page **period index happens to be
chronological**: period 01 is the earlier window. The seed's ordering is
correct either way.

| Chronological order | Window | Amount | JCM page period index | Arithmetic from the monitoring report |
| --- | --- | --- | --- | --- |
| 1st | 06 Jul 2019 – 31 Dec 2020 | **30,312** | **01** | MR_20190706-20201231: 10,749 (13,487 MWh × 0.797) + 19,563 (24,546 MWh × 0.797) = 30,312 |
| 2nd | 01 Jan 2021 – 31 Dec 2024 | **90,865** | **02** | MR_20210101_20241231: 22,483 + 23,705 + 22,862 + 21,815 = 90,865 (EG 28,210 / 29,744 / 28,686 / 27,372 MWh, all × 0.797) |

Both amounts are paired with the correct window in the seed. **Confirmed.**

## Monitoring provenance — and who owns the MRV procedure

`MSS` names three roles, and the third is the one that matters:

- **Project manager** — planning, implementation, monitoring results and
  reporting; and "data monitored and required for verification and issuance be
  kept and archived electronically for **two years after the final issuance of
  credits**" (the same retention rule MN007 carries).
- **Operator** — checking data transmitted and recorded via SCADA, or manual
  recording when electronic recording is unavailable.
- **Representative Participant (Sharp Energy Solutions Corporation)** —
  "1) Confirming the monthly power generation data from O&M report as an
  inverter. 2) **Taking a responsibility of MRV procedure for issuing JCM
  credit.**"

So on MN006 the MRV procedure is explicitly owned by the **Japanese** project
participant. That is the direct opposite of MN007 (2026), where `MSS` assigns
MRV responsibility to the **PMU in the Ministry of Energy of Mongolia**. Read
side by side, the two spreadsheets show the handover of MRV ownership from the
foreign partner to the Mongolian state — which is precisely the transition a
national registry is supposed to complete.

Metering detail from `MPS(input)` I8, absent from the PDD: accuracy per
IEC 62053-22 class 0.1S / 0.2S / 0.5S, monthly recording, Option C, and the
meter "will be calibrated every 8 years along with the Mongolian standard".

## Article 6 / ITMOs / corresponding adjustment

**Nothing** — and this is the notable one, because MN006 was registered
**2 June 2023**, well after the Article 6 rulebook was agreed at COP26, and
its second verification report was completed **4 March 2026**. There is still
no mention of Article 6, ITMOs, corresponding adjustment, authorisation or the
Paris Agreement anywhere in its extractable documents. The only related item
is §C.5 "Assessment of avoidance of double registration" in the verification
report. On this evidence the JCM paperwork has not changed at all between 2017
and 2026.

## Cache gap found

`JCM_MN006_Vrf_Rep_20190706-20201231.pdf` has **no `.txt` extraction at all**
(not merely an empty one), and `JCM_MN006_MoC_24062025.txt` (5 bytes),
`JCM_MN006_Reg_Req.txt` (1 byte) and `JCM_MN006_Val_Rep.txt` (19 bytes) are
effectively empty. The directory README's list of scanned-image PDFs named
only the verification report; it should name all four. Corrected there.

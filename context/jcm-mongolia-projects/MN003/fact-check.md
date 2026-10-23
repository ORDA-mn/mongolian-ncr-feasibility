# MN003 — fact-check against primary sources (2026-08-18)

Sources read: `JCM_MN003_PDD.pdf`, `JCM_MN003_MP.xlsx` (newly extracted to
`JCM_MN003_MP.txt`), all three monitoring reports, all three verification
reports, the newly fetched validation report and Sustainable Development
Contribution Report, the JCM registry General tab (re-fetched 2026-08-18),
`issuance.md`, and the MN003 block of `scripts/seed-demo-data-jcm.sh`
(read only).

> **Status since the audit:** the grid emission factor (now 0.797), the derived MWh
> figures, the monitoring frequency (now Monthly) and the missing Everyday
> Farm LLC participant have since been corrected in the seed. The cycle-3
> verifier (KBS) is not yet reflected. The tables below record the seed as
> audited.

## Documents fetched

| Claimed missing in `README.md` | Reality |
| --- | --- |
| Validation report | Published as `JCM_MN_F_Val_Rep_MN003.pdf`. **Fetched, 21 pages, extracts cleanly** to `.txt`. |
| — | Also fetched `JCM_MN003_SDCR_20180601_20201231.pdf`, a Sustainable Development Contribution Report linked from the project page and not previously cached. Extracts cleanly. |

The registration request (`JCM_MN_F_Reg_Req_MN003.pdf`) and the MoC were
already cached; both are 1-page scanned images with no text layer.

**The validation report validated a different project size.** Its A.1 reads
"Installation of **2.1MW** Solar Power Plant for Power Supply In Ulaanbaatar
Suburb", completed 15 March 2017 by Japan Management Association. The PDD
(ver03.1) explains: 2.3MW was planned at validation, the plant started in
August 2017 at 2.3MW and reached 12.7MW in November 2017. The registered
title says 12.7 MW. That is what MN003's "Post-registration changes" tab is
about, and it is the one project of the three where the validated design and
the built asset genuinely differ.

## Seeded values

| Seeded field | Value in seed | Verdict | Source |
| --- | --- | --- | --- |
| Project title | "Installation of 12.7 MW Solar Power Plant…" | **Confirmed** | PDD A.1; registry General tab |
| Methodology | MN_AM003 Version 2.0 | **Confirmed** | PDD B.1 ("ver02.0"); MP header `JCM_MN_AM003_ver02.0` |
| Project proponent | Bridge LLC | **Confirmed** | registry General tab, PDD A.4 |
| Participants (Mongolia) | Bridge LLC only | **CONTRADICTED (incomplete)** | PDD A.4 and registry General tab both list **"Bridge LLC, Everyday Farm LLC"**. Everyday Farm is named in the seed's free-text `introduction` but omitted from the structured participants array. |
| Participants (Japan) | FARMDO CORPORATION | **Confirmed** | PDD A.4 |
| Project start | 2017-08-26 | **Confirmed** | PDD A.5 ("26/08/2017") |
| Location | Ulaanbaatar / Songinokhairkhan / West-6, 1/2 km west of crossing 361 | **Confirmed** | PDD A.3 |
| Coordinates 48.0361, 106.5183 | | **Partly confirmed** | PDD A.3 gives a four-corner polygon (a–d), not a point. Latitude 48.0361 is exactly corner a (N48°2'10"). Longitude 106.5183 is ~14″ east of corner a's E106°31'1" (=106.5169) and outside the a–d longitude span 106.5106–106.5203 only at the margin. Cosmetically off; same site. |
| Ex-ante 12,009 tCO2e/yr, 157,133 total over 2017–2030 | | **Confirmed** | PDD C.3 total 157,133; 1,016 in 2017 then 12,009/yr; `MPS(input)` B17 = 12009 |
| **EFgrid 0.9464 tCO2/MWh** | | **CONTRADICTED** | The real reference emission factor is **0.797 tCO2/MWh**. It appears as `MPS(input_separate)` C7 = 0.797, `MPS(calc_process)` G9 = 0.797, PDD Table 2 source note ("EFREgrid, 0.797 tCO2/MWh is applied"), and in all three monitoring reports. 0.9464 appears in no source document. |
| "Approximately 12,694 MWh/year (based on ex-ante estimate)" | | **CONTRADICTED** | Ex-ante generation is **15,068.575 MWh/p** (`MPS(input)` E8 = `SUM(MPS(input_separate)!B7:B106)`). 12,694 ≈ 12,009 ÷ 0.9464 — it is a downstream consequence of the wrong emission factor. The correct figure, 12,009.6 ÷ 0.797, is 15,068.5 MWh. |
| Verification report: "grid emission factor (0.9464 tCO2/MWh) = 8,880 tCO2" | | **CONTRADICTED** | Real arithmetic: 2,396.4 + 8,747.6 = 11,144 MWh × 0.797 = 8,880 tCO2e. |
| "Approximately 9,388 MWh (first monitoring period…)" | | **CONTRADICTED** | Metered generation for period 1 is **11,144 MWh** (`JCM_MN003_MR_20170826_20180531`, EGi,p 2,396.4 + 8,747.6). 9,388 is again 8,880 ÷ 0.9464. |
| monitoringFrequency "Continuous"; measurement method "Continuous measurement via electricity meter" | | **CONTRADICTED** | `MPS(input)` Table 1 col (i) = **"Monthly"**, and col (h): "The reading of electricity meter is **recorded manually by operator**. Facility manager carries out the double check of input data every month." MN003 is a monthly manual-read project, not a continuous-telemetry one. |
| monitoringEquipment "Electricity meter and pyranometer" | | **Confirmed** | PDD B.2 Criterion 3 |
| Technologies: crystalline silicon PV, IEC 61215/61646/62108 + IEC 61730-1/2 | | **Confirmed** | PDD B.2 Criteria 1–2 |
| Project emissions zero; ERy = REy | | **Confirmed** | `MPS(calc_process)` G14 PEp = 0; PDD C.1/C.3 project emissions 0.0 every year |
| Public funding: MOEJ JCM Model Projects, partial | | **Confirmed** | PDD A.6 ("less than half of the initial investment") |
| Verifier = Japan Management Association, all three cycles | | **Confirmed for cycles 1–2 / CONTRADICTED for cycle 3** | Vrf Reps for 2017-08-26–2018-05-31 and 2018-06-01–2020-12-31 name JMA. The 2021-01-01–2024-12-31 report names **TPE-MN-010 KBS Certification Services Ltd.** The seed's cycle-3 executive summary and certification statement still say JMA. |
| Crediting period 2017-08-26 → 2030-12-31, "14 years" | | **Confirmed** | PDD C.3 runs 2017–2030 |
| completionDate 2017-04-06 | | **Silent** | No source document gives this date. Validation completed 15 Mar 2017; registered 26 May 2017 (SDCR A.2); operation started 26 Aug 2017. |
| monitoringQAProcedures "Annual meter calibration per national metrology standards" | | **Silent** | The MP's stated QA is the facility manager's **monthly** double-check of input data plus PPA-compliant certified meters. No annual calibration requirement appears. |
| otherElementsOfMonitoringPlan "responsibilities rest with Bridge LLC" | | **Silent** | `MSS` assigns roles to "Project Manager", "Facility Managers", "Operators" without naming an organisation. |
| Lifetime | not seeded | **Silent** | PDD A.5: 20 years |

## Amounts and windows — all correct, ordering holds

| Cycle | Seeded window | Seeded amount | MR sub-period ERs | Sum | `issuance.md` |
| --- | --- | --- | --- | --- | --- |
| 1 | 2017-08-26 → 2018-05-31 | 8,880 | 1,909 + 6,971 | **8,880** | period 02, 8,880 ✓ |
| 2 | 2018-06-01 → 2020-12-31 | 35,419 | 7,688 + 15,176 + 12,555 | **35,419** | period 01, 35,419 ✓ |
| 3 | 2021-01-01 → 2024-12-31 | 59,770 | 15,011 + 15,719 + 14,554 + 14,486 | **59,770** | period 03, 59,770 ✓ |

The seed orders MN003 chronologically 8,880 → 35,419 → 59,770, i.e. source
period 02 → 01 → 03 — the same non-chronological page indexing as MN001 and
MN002. Every amount is paired with the right monitoring window. Total
104,069 tCO2e matches the seed header comment.

## Ex-ante calculation — from the spreadsheet

`MPS(calc_process)`, live formulas:

- `G6` ERp = `G12-G14` = **12,009.654275 tCO2/p**, rounded down to 12,009 by
  `MPS(input)` B17 = `ROUNDDOWN(MPS(calc_process)!G6, 0)`
- `G12` REp = `SUMPRODUCT(MPS(input_separate)!B7:B106, MPS(input_separate)!C7:C106)`
  — a per-PV-system sum over 100 rows, of which MN003 uses one:
  15,068.575 MWh × 0.797 tCO2/MWh
- `G14` PEp = **0**, hard-coded
- Default table: national grid (CES, WES, AUES, EES, SES) 0.797 tCO2/MWh;
  captive diesel generator 0.533 tCO2/MWh

## Monitoring provenance

Materially weaker than MN001/MN002, and worth saying out loud. Option C
(actual measurement) via an electricity meter selected under the **Power
Purchase Agreement** and certified by the corresponding Mongolian agency —
but the reading is taken **manually by an operator** and entered **monthly**,
with the facility manager double-checking the entered values once a month.
There is no data logger and no telemetry in the monitoring plan (the PDD's
A.6 mentions Japanese support for a telemeter system, but the MP does not
rely on one).

`MSS` roles: **Project Manager** — planning, implementation, monitoring
results and reporting; **Facility Managers** — in charge of the monitoring
procedure, monitoring equipment, and training of monitoring personnel, plus
the monthly double-check; **Operators** — read the meter and record the
value. None is tied to a named organisation.

## Sustainable development

The newly fetched SDCR (period 2018-06-01 – 2020-12-31) is a 19-item checklist
covering pollution, biodiversity, safety, labour and community. Two items are
flagged: general and electronic waste, transported and treated per local
regulations, and groundwater — not used for electricity production, but the
co-located Agriculture Department draws on four wells for farming. A concrete
example of what a registry holds besides tonnes.

## Article 6 / ITMOs

**Nothing.** No mention of Article 6, ITMOs, corresponding adjustment, the
Paris Agreement, or authorisation in any MN003 document, including the
newly fetched validation report and SDCR. Every "authorised" is a signatory.
Same as MN007 and as MN001/MN002.

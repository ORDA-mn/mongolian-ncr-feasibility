# MN002 — fact-check against primary sources (2026-08-18)

Sources read: `pdd_file_MN002.pdf`, `JCM_MN002_MP.xlsx` (newly extracted to
`JCM_MN002_MP.txt`), all three monitoring reports, all three verification
reports, the JCM registry General tab (re-fetched 2026-08-18), `issuance.md`,
and the MN002 block of `scripts/seed-demo-data-jcm.sh` (read only).

> **Status since the audit:** the CARBOROBOT C300 additionality text has since been
> corrected in the seed. The per-cycle verifier change (LCTC for cycles 2–3)
> is not yet reflected. The tables below record the seed as audited.

## Documents: nothing is missing

| Claimed missing in `README.md` | Reality |
| --- | --- |
| Validation report | Published as `validation_file_MN002.pdf`, labelled "Validation report(PDF)". **Fetched.** 12 pages, scanned image, no text layer — `.txt` is empty. |
| Registration request | Already cached as `registration_file_MN002.pdf`, labelled "Registration request form". 1 page, scanned image, empty `.txt`. |
| Third monitoring report | Already cached as `MN002_MR.pdf` — the first period (15 Sep 15 – 2 May 16). Undated filename, hence the miscount. Three MRs, three Vrf Reps, three periods. |

## Seeded values

| Seeded field | Value in seed | Verdict | Source |
| --- | --- | --- | --- |
| Project title | "Centralization of heat supply system…Bornuur soum Project" | **Confirmed** | PDD A.1; registry General tab |
| Methodology | MN_AM002 Ver 1.0 | **Confirmed** | PDD B.1; registry General tab |
| Project proponent | ANU-SERVICE CO.,LTD. | **Confirmed** | PDD A.4 |
| Participants MN / JP | ANU-SERVICE / SUURI-KEIKAKU | **Confirmed** | PDD A.4 |
| Host party | Mongolia | **Confirmed** | PDD A.3 |
| Project start | 2014-09-27 | **Confirmed** | PDD A.5 ("27/09/2014") |
| Location | Tuv aimag / Bornuur soum | **Confirmed** | PDD A.3 |
| Coordinates 48.4647, 106.2572 | | **Confirmed** | PDD A.3 = 48°27'53", 106°15'26" — exact decimal conversion |
| Ex-ante 206 tCO2e/yr, 1,236 total | | **Confirmed** | PDD C.3 (206 × 2015–2020 = 1,236); `MPS(input)` B19 = 206 |
| Technologies: EKOEFEKT 600, 650 kW × 3, rotary grate, replacing 7 old boilers | | **Confirmed** | PDD A.2 and B.2 criteria 2–3 |
| EFCO2,grid 1.1030 tCO2/MWh | | **Confirmed** | `MPS(input)` E15 = 1.103 |
| Monitored params PHp, HMPp; heatmeter + data logger + telemeter; continuous, hourly | | **Confirmed** | `MPS(input)` Table 1, cols I/J; PDD C.2 |
| ERp = REp − PEp description | | **Confirmed** | `MPS(calc_process)` G6 = G12 − G18 |
| Public funding: MOEJ JCM Model Projects | | **Confirmed** | PDD A.6 |
| Additionality mentions "CARBOROBOT C300" | | **CONTRADICTED** | CARBOROBOT C300 is **MN001's** boiler (MN001 PDD A.2, B.2). MN002's is EKOEFEKT 600. Residual copy-paste from the MN001 block; the seed's own `technologies` field says EKOEFEKT 600, so the record contradicts itself. |
| Verifier = National Renewable Energy Center, all three cycles | | **Confirmed for cycle 1 / CONTRADICTED for cycles 2–3** | `MN002_Vrf_Rep-1.pdf` A.1 = National Renewable Energy Center. `JCM_MN002_Vrf_Rep_20160919_20180515.pdf` and `…_20180915-20201231.pdf` A.1 = **Low Carbon Technology Center (LCTC), Mongolia**. The seed names NREC in cycle 2 and 3 executive summaries and certification statements. |
| Crediting period 2014-09-27 → 2020-12-31, "6 years" | | **Confirmed (with a nuance)** | PDD C.3 credits 2015–2020 inclusive; project operation starts 27/09/2014. Six credited years, start date one year earlier. |
| estimatedProjectCost 400000 | | **Silent** | No project cost appears in the PDD, MP or any report. |
| Sectoral scope ENERGY_INDUSTRIES | | **Confirmed** | MP header "Sectoral scope: 01" |
| Lifetime | not seeded | **Silent** | PDD A.5 gives 15 years; registry General tab agrees. |

## Amounts and windows — all correct, ordering holds

| Cycle | Seeded window | Seeded amount | MR sub-period ERs | Sum | `issuance.md` |
| --- | --- | --- | --- | --- | --- |
| 1 | 2015-09-15 → 2016-05-02 | 107 | 50 + 57 | **107** | period 02, 107 ✓ |
| 2 | 2016-09-19 → 2018-05-15 | 208 | 34 + 102 + 72 | **208** | period 01, 208 ✓ |
| 3 | 2018-09-15 → 2020-12-31 | 322 | 56 + 81 + 59 + 68 + 58 | **322** | period 03, 322 ✓ |

The seed orders MN002 chronologically 107 → 208 → 322, i.e. source period
02 → 01 → 03, the same non-chronological page indexing as MN001. Every amount
is paired with the right monitoring window. Total 637 tCO2e matches the seed
header comment.

## Ex-ante calculation — from the spreadsheet

`MPS(calc_process)` holds the arithmetic as formulas:

- `G6` ERp = `G12-G18` = **206 tCO2/p**
- `G13` REp = `ROUNDDOWN(PHp / ηRE,HOB × EFCO2,coal, 0)` = **1,746 tCO2/p**
- `G18` PEp = fossil 1,526 + electricity 14 = **1,540 tCO2/p**
- `MPS(input)` E8 PHp = 10,238 GJ/p, itself
  `ROUND((56/201*E9)*650*2/180,0)`; E9 HMPp = 5,088 h/p; RPCPJ,HOB = 2.3 kW
- Same defaults as MN001: EFCO2,coal 0.0909, ηRE 0.533, ηPJ 0.61,
  EFCO2,grid 1.103

1,746 − 1,540 = 206, and PDD C.3 prints exactly those three columns.

## Monitoring provenance

Identical structure to MN001. Option C actual measurement; heatmeter per
**MNS 6241:2011**, ±5% per **MNS 4549:2005**, 4-yearly mandatory verification;
hourly logging, daily telemeter collection, daily computer + monthly CD
backup; missing data filled by the hourly minimum excluding abnormal values.

`MSS`: **Job Manager of SUURI-KEIKAKU CO.,LTD.** owns the monitoring activity
and QA/QC; **Civil Engineer of ANU-SERVICE CO.,LTD.** archives data and runs
the telemeter system; **Senior Engineer of ANU-SERVICE** operates the boiler.

The verification reports show the meter chain being audited in practice: CAR01
in `MN002_Vrf_Rep-1` is a missing State Authorized Entity inspection seal on
the heatmeter, and the later report records the installations being verified
by the **State Authorized Entity — Ulaanbaatar Heating Network Company** in
August 2016.

## Article 6 / ITMOs

**Nothing.** No mention of Article 6, ITMOs, corresponding adjustment, the
Paris Agreement, or authorisation in any MN002 document. Every "authorised"
is a signatory or the State Authorized Entity that seals heatmeters.

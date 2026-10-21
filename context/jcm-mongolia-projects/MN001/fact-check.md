# MN001 — fact-check against primary sources (2026-08-18)

Sources read: `pdd_file_MN001.pdf`, `JCM_MN001_MP.xlsx` (newly extracted to
`JCM_MN001_MP.txt`), all three monitoring reports, all three verification
reports, the JCM registry General tab (re-fetched 2026-08-18), and
`issuance.md`.

## MN001 is no longer in the seed

`scripts/seed-demo-data-jcm.sh` no longer seeds MN001 — commit 6ea1942a6
("Remove MN001 from the seed, per the JCM secretariat") deleted its project
block and its two repeat cycles. There is therefore **no seeded MN001 data to
fact-check**; what follows verifies the cached documents and `issuance.md`
instead, so the figures are on record if MN001 is ever restored.

MN002 is also a coal HOB project by the same participants. The secretariat
asked for "the first coal project" and MN002 was kept deliberately; flagging
only so nobody is surprised.

## Documents: nothing is missing

`README.md` recorded MN001 as having no validation report, no registration
request, and one monitoring report fewer than it has verification reports.
All three claims are wrong:

| Claimed missing | Reality |
| --- | --- |
| Validation report | Published as `validation_file_MN001.pdf`, labelled "Validation report(PDF)" on the project page. **Fetched.** 12 pages, scanned image, no text layer — `.txt` is empty. |
| Registration request | Already cached as `registration_file_MN001.pdf`, labelled "Registration request form" on the project page. 1 page, scanned image, empty `.txt` — which is why it was not recognised. |
| Third monitoring report | Already cached as `MN001_MR.pdf` — the first period (20 Sep 15 – 15 May 16). Its filename carries no dates, which is why it was miscounted. Three MRs, three Vrf Reps, three periods. |

## Ex-ante figures — from the spreadsheet

`JCM_MN001_MP.xlsx`, sheet `MPS(calc_process)`, publishes the whole
calculation as live formulas:

- `G6` ERp = `G12-G18` = **92 tCO2/p**
- `G13` REp = `ROUNDDOWN(PHp / ηRE,HOB × EFCO2,coal, 0)` = **805 tCO2/p**
- `G18` PEp = fossil `ROUNDUP(PHp / ηPJ,HOB × EFCO2,coal,0)` = 705, plus
  electricity `ROUNDUP(ECp × EFCO2,grid,0)` = 8 → **713 tCO2/p**
- Defaults: EFCO2,coal 0.0909 tCO2/GJ (IPCC 2006 lignite), ηRE,HOB 0.533,
  ηPJ,HOB 0.61, EFCO2,grid 1.103 tCO2/MWh, RPCPJ,HOB 1.2 kW
- `MPS(input)` E8 PHp = 4,725 GJ/p, itself a formula
  `ROUND((56/201*E9)*300*2/180,0)`; E9 HMPp = 5,088 h/p =
  `(31+30+31+31+28+31+30)*24`

92 × 6 years = 552 tCO2e, matching PDD section C.3 (2015–2020) and the
registry General tab.

## Issued totals reconcile exactly

Each monitoring report sums its own sub-periods to the issued total:

| Period (chronological) | Window | MR sub-period ERs | Sum | `issuance.md` |
| --- | --- | --- | --- | --- |
| 1 (page index 02) | 20 Sep 15 – 15 May 16 | 18 + 32 | **50** | 50 ✓ |
| 2 (page index 01) | 20 Sep 16 – 15 May 18 | 23 + 59 + 36 | **118** | 118 ✓ |
| 3 (page index 03) | 15 Sep 18 – 31 Dec 20 | 26 + 33 + 27 + 30 + 23 | **139** | 139 ✓ |

The non-chronological page indexing described in `README.md` holds.

## Verifier changed mid-project

- Period 1 — **National Renewable Energy Center, Mongolia** (`MN001_Vrf_Rep.pdf`)
- Periods 2 and 3 — **Low Carbon Technology Center (LCTC), Mongolia**
  (`JCM_MN001_Vrf_Rep_*.pdf`)

The registry General tab still names TPE-MN-013 National Renewable Energy
Center, because that field records the *validating* TPE, not each period's
verifier.

## Monitoring provenance

`MPS(input)` Table 1 and `MSS`: PHp is measured by a heatmeter (Option C,
actual measurement) meeting **MNS 6241:2011**, accepted uncertainty ±5% per
**MNS 4549:2005**, subject to mandatory 4-yearly verification under the
Mongolian Agency for Standardization and Metrology order #A384 of 2014-12-09.
Recorded hourly in the heatmeter's built-in data logger, collected daily over
a telemeter system, backed up daily to computer and monthly to CD. Missing
data is filled with the hourly minimum (excluding abnormal values) of the
available record.

MRV ownership (`MSS`): the **Job Manager of SUURI-KEIKAKU CO.,LTD.** (Japan)
is responsible for overall monitoring activity and QA/QC; the **Civil
Engineer of ANU-SERVICE CO.,LTD.** (Mongolia) archives the data and maintains
the monitoring points; the **Senior Engineer of ANU-SERVICE** operates the
boiler. The MRV procedure is owned in Japan and executed in Mongolia.

Verification reports record real non-conformities: CAR 01 in `MN001_Vrf_Rep`
is "Absence of inspection seal by the State Authorized Inspection Entity on
the heatmeter" — the heatmeter's legal-metrology seal was missing and had to
be resolved before credits issued.

## Article 6 / ITMOs

**Nothing.** No mention of Article 6, ITMOs, corresponding adjustment, the
Paris Agreement, or authorisation in any MN001 document. Every occurrence of
"authorised" refers to a signatory or to Mongolia's State Authorized
Inspection Entity for meter sealing. Same as MN007.

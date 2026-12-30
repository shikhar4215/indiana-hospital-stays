# Findings

**Main question:** Which Indiana hospitals should a private insurer work with first to shorten long stays, based on extra inpatient days in 2025 compared with the state average for the same illness and severity?

Every number here comes from a query or notebook saved in this repo.

## Recommendations

**Main: start with Southlake's Medicare Advantage patients, and review septicemia, heart failure and acute kidney injury stays first.** These patients stay about 2.4 days longer than the state average for the same illness and severity, across 2,824 stays (finding 05). For septicemia the gap is 5.62 days per stay (finding 12). The data doesn't show why, so the insurer should review cases with the hospital before changing anything.

**Add-on, for insurers with Medicaid plans: ask Michiana Behavioral Health about its long Medicaid stays.** It has the most extra Medicaid days in the state: 6,256 across 865 stays (finding 11). Most of them come from 187 Medicaid Managed Care stays, which average about 41 days (finding 05). It may run a long-stay program, which this data can't show, so find that out before treating it as a problem.

**Why not the largest total?** Ascension St. Vincent has the most extra days (12,282), but it is also the largest of the five hospitals and runs only 0.53 days over per stay (finding 02). It is the next place to look.

## Summary

- **Four general hospitals have the most extra days:** Ascension St. Vincent Indianapolis, IU Health Methodist, Methodist Hospitals Southlake and IU Health University. Together they have 39,815 extra days.
- **Southlake has the most per stay** of the four, at 1.56 extra days.
- **Medicare Advantage is the largest part.** It makes up about 60% of the extra days at these four hospitals, from 39% of the stays.
- **Across the state, Medicare Advantage patients stay about 0.37 days longer** than similar Traditional Medicare patients. This is very unlikely to be chance (p < 0.001).
- **Michiana is reported separately** because it is a mental health hospital. It used twice the expected days.
- **Main limitation:** the data shows where stays run longer than expected, not why or what they cost the insurer.

## How to read the numbers

| Term | Meaning |
| --- | --- |
| Private insurer stays | Medicare Advantage, Medicaid Managed Care, Medicaid HIP, Anthem Commercial and Other Commercial |
| Expected days | The days a hospital would have used if each stay matched the state average for the same illness and severity |
| Extra days | Actual days minus expected days |
| Extra per stay | Extra days divided by number of stays |
| Ratio | Actual days divided by expected days. 1.00 is the state average |

---

## 01. Medicare Advantage is the largest payer group

*Query: `sql/01_payer_totals.sql`*

- Medicare Advantage has 183,681 stays, 24.3% of all stays.
- Its average stay is 5.54 days, compared with 5.23 for Traditional Medicare.

**Check:** stays for all payers add up to 755,994.

**Limitation:** this doesn't show that Medicare Advantage causes longer stays. Illness and severity aren't compared yet (see finding 06).

---

## 02. Ascension St. Vincent has the most extra days, and Southlake has the most per stay among general hospitals

*Query: `sql/02_extra_days_by_hospital.sql`*

![Bar chart of the five hospitals with the most extra days in 2025](../images/top5_extra_days.png)

Private insurer stays only, for hospitals with 500 or more of them.

| Rank | Hospital | Type | Stays | Extra days | Extra per stay |
| ---: | --- | --- | ---: | ---: | ---: |
| 1 | Ascension St. Vincent Hospital Indianapolis | General | 23,040 | 12,282 | 0.53 |
| 2 | Indiana University Health Methodist Hospital | General | 14,822 | 10,491 | 0.71 |
| 3 | Methodist Hospitals, Southlake Campus | General | 5,510 | 8,584 | 1.56 |
| 4 | Indiana University Health University Hospital | General | 7,120 | 8,458 | 1.19 |
| 5 | Michiana Behavioral Health | Mental health | 1,244 | 8,125 | 6.53 |

- The largest hospitals lead on total extra days partly because of their size.
- Southlake has the most extra days per stay of the four general hospitals.

**Decision:** mental health, children's and rehab hospitals stay in the ranking, but they are labeled and reported separately, because they keep patients longer by design. This covers Michiana in the top five, and Riley (children's) and two rehab hospitals in the top ten.

**Check:** before the 500-stay filter, actual and expected days match across the state, apart from rounding.

**Limitation:** this shows where stays run long, not why.

---

## 03. The top five stays the same with different cutoffs

*Query: `sql/03_ranking_check.sql`*

- The top five stays the same, in the same order, with cutoffs of 300, 500 and 1,000 stays, and without rows averaging over 90 days.
- With a 1,000-stay cutoff, Community Rehabilitation Hospital North (808 stays) leaves the top ten.
- Without the very long stays, only 6th and 7th place swap. Riley drops from 6,986 to 4,917 extra days, so a small number of very long stays drives much of its total.

---

## 04. Septicemia is the top source at all four general hospitals, but no single illness explains the problem

*Query: `sql/04_illnesses_at_top_hospitals.sql`*

Top five hospitals from finding 02, counting only illnesses with 30 or more stays at the hospital.

| Hospital | Extra days from septicemia |
| --- | ---: |
| IU Health Methodist | 1,608 |
| Ascension St. Vincent | 1,529 |
| Southlake | 1,091 |
| IU Health University | 861 |
| **Total** | **5,089** |

- That is about 13% of the 39,815 extra days at these four hospitals.
- Southlake has the most extra days per septicemia stay: 4.49.
- Michiana is different. Two illness groups make up about 98% of its 8,125 extra days: depressive disorders (4,414) and impulse control and development disorders (3,512).

---

## 05. Medicare Advantage makes up about 60% of the extra days at the four general hospitals

*Query: `sql/05_payer_groups_at_top_hospitals.sql`*

Each payer group is compared with its own state average (version B), because Medicare Advantage patients are mostly older. Totals here differ a little from finding 02 for that reason.

- Medicare Advantage accounts for 23,661 of 39,144 extra days (about 60%), from 39% of the stays.
- The four general hospitals run long for almost every private payer group. The exception is Other Commercial at IU Health Methodist, which is at normal (0.02 extra days per stay).

### Southlake: Medicare Advantage stands out

![Bar chart of extra days per stay at Southlake by payer group](../images/southlake_by_payer.png)

Medicare Advantage stays run 2.43 days over normal. The other groups are between 0.32 and 0.80.

### Michiana: a small group of stays drives most of the total

![Bar chart of extra days at Michiana by payer group](../images/michiana_by_payer.png)

187 Medicaid Managed Care stays account for 6,159 of its 8,271 extra days (about 74%). They average about 41 days each.

**Check:** comparing with all private patients instead (version A) gives the same main story.

**Limitation:** the data has no patient age, so age differences inside a payer group can't be ruled out.

---

## 06. Medicare Advantage patients stay longer than similar Traditional Medicare patients

*Query: `sql/06_ma_vs_traditional.sql`*

All Indiana hospitals, same illness and severity, only where both groups have 30 or more stays (603 comparisons).

- Medicare Advantage stays were longer in 467 of 603 comparisons (77%).
- Weighted by number of stays, the gap is 0.37 days per stay, or 64,485 extra days statewide.
- The overall gap before matching was 0.31 days (finding 01), so the mix of illnesses and severity doesn't explain it.

**Tested:** the gap is bigger than chance (see finding 10).

**Limitation:** this doesn't show why. The data has no age, discharge destination or approval delays.

---

## 07. Michiana uses twice the expected days, even against other mental health hospitals

*Query: `sql/07_mental_health_hospitals.sql`*

Mental health hospitals are those with 90% or more of their private stays in illness codes 740 to 776, and 500 or more private stays (7 hospitals). Only their mental health stays are counted.

- Michiana used 16,161 days when 8,036 were expected (ratio 2.01).
- The other six range from 0.78 to 1.21, and together they are at 1.01. So being a mental health hospital doesn't explain Michiana's gap.

**Limitation:** Michiana may offer longer programs or treat a different age group. The data can't show this, so it is a place to look first, not proof of a problem.

---

## 08. Base table for the dashboard

*Query: `sql/08_powerbi_base_table.sql`*

No finding here. This table feeds the Power BI dashboard, with one row per hospital, payer group and illness.

- It has 50,607 rows and holds raw totals only. Ratios are calculated in Power BI, so they stay correct when someone filters.
- Each hospital has a type. Of the 97 ranked hospitals, 86 are general, 7 mental health, 3 rehab and 1 children's.

**Check:** 486,858 stays and 2,364,658 actual days, which matches the totals used in finding 02.

---

## 09. The top five hold up without small, shaky averages

*Query: `sql/09_ranking_without_small_averages.sql`*

Some state averages are based on fewer than 30 stays, so one hospital could be compared mostly with itself. This query leaves those averages out.

- The same five hospitals stay on top. Michiana (8,125 extra days) and IU Health University (7,916) swap 4th and 5th place.
- The biggest change among the top five is IU Health University, from 8,458 to 7,916 extra days.
- So the ranking doesn't depend on small, unreliable averages.

---

## 10. The Medicare Advantage gap is bigger than chance, at every severity level

*Notebook: `notebooks/05_statistics.ipynb`*

Wilcoxon signed-rank test on 603 matched pairs. Each pair compares the average stay of Medicare Advantage and Traditional Medicare patients with the same illness and severity.

- The gap is very unlikely to be chance (p < 0.001).
- The median gap is 0.38 days. Weighted by number of stays, it is 0.37 days (finding 06), so both ways of measuring agree.

![Bar chart of the Medicare Advantage gap by severity level](../images/ma_gap_by_severity.png)

- Medicare Advantage stays were longer in 72% to 84% of the pairs at every level, and all four levels have p < 0.001.
- The gap is largest in days for the sickest patients. They also stay longer in general, so there is more room for a gap.

**Limitation:** the test shows a real difference, not its cause. The data has no age, discharge destination or approval delays.

---

## 11. For Medicaid plans, Michiana has the most extra days

*Query: `sql/11_medicaid_extra_days.sql`*

Medicaid Managed Care and Medicaid HIP stays only, compared with the state average for the same Medicaid patients. Hospitals with 500 or more of these stays (56 hospitals).

| Rank | Hospital | Type | Stays | Extra days | Extra per stay |
| ---: | --- | --- | ---: | ---: | ---: |
| 1 | Michiana Behavioral Health | Mental health | 865 | 6,256 | 7.23 |
| 2 | Ascension St. Vincent Hospital Indianapolis | General | 5,928 | 3,640 | 0.61 |
| 3 | Indiana University Health Methodist Hospital | General | 2,546 | 2,240 | 0.88 |
| 4 | Indiana University Health University Hospital | General | 1,073 | 1,681 | 1.57 |
| 9 | Methodist Hospitals, Southlake Campus | General | 1,507 | 604 | 0.40 |

- Southlake is 3rd for all private insurers but only 9th for Medicaid, so its problem is mostly Medicare Advantage.
- The best place to start depends on which plans the insurer sells.

**Limitation:** the data shows the payer group, not the insurance company. It can't show how many of these stays belong to any one insurer.

---

## 12. Septicemia is the top Medicare Advantage problem at both Southlake and IU Health Methodist, but it runs longer at Southlake

*Query: `sql/12_medicare_advantage_illnesses.sql`*

Medicare Advantage stays only, compared with the state average for the same Medicare Advantage patients. Illnesses with 30 or more stays at the hospital.

| Hospital | Illness | Stays | Extra days | Extra per stay |
| --- | --- | ---: | ---: | ---: |
| Southlake | Septicemia | 151 | 849 | 5.62 |
| Southlake | Heart failure | 229 | 450 | 1.96 |
| Southlake | Acute kidney injury | 101 | 326 | 3.23 |
| IU Health Methodist | Septicemia | 428 | 973 | 2.27 |
| IU Health Methodist | Cardiac catheterization for non-coronary conditions | 115 | 593 | 5.16 |
| IU Health Methodist | Infections with an operating room procedure | 110 | 277 | 2.52 |

- Septicemia is number 1 at both, but runs 5.62 days over normal per stay at Southlake, compared with 2.27 at IU Health Methodist.
- Southlake's top three add up to 1,625 of its 6,865 Medicare Advantage extra days (about 24%). The rest is spread over many illnesses.

**Limitation:** this shows which illnesses to review first, not why those stays run long.

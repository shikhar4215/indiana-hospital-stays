# Findings

Every number here comes from a query saved in this repo.

## 01. Who pays for the stays (`sql/01_payer_totals.sql`)

- Medicare Advantage is the largest payer group: 183,681 stays, 24.3% of all stays.
- Its average stay is 5.54 days, compared with 5.23 for Traditional Medicare.
- This doesn't show that Medicare Advantage causes longer stays. Illness and severity aren't compared yet (see query 06).
- Check: stays for all payers add up to 755,994.

## 02. Hospitals with the most extra days (`sql/02_extra_days_by_hospital.sql`)

Private insurer stays only, for hospitals with 500 or more of them. "Expected" is the state average for the same illness and severity.

| Rank | Hospital                                      | Stays  | Extra days | Extra per stay |
| ---- | --------------------------------------------- | ------ | ---------- | -------------- |
| 1    | Ascension St. Vincent Hospital Indianapolis   | 23,040 | 12,282     | 0.53           |
| 2    | Indiana University Health Methodist Hospital  | 14,822 | 10,491     | 0.71           |
| 3    | Methodist Hospitals, Southlake Campus         | 5,510  | 8,584      | 1.56           |
| 4    | Indiana University Health University Hospital | 7,120  | 8,458      | 1.19           |
| 5    | Michiana Behavioral Health                    | 1,244  | 8,125      | 6.53           |

- The largest hospitals lead on total extra days partly because of their size. Southlake has the most extra days per stay of the four general hospitals.
- Decision: Michiana is a mental health hospital, so it is kept but reported separately.
- Check: before the 500-stay filter, actual and expected days match across the state, apart from rounding.
- This shows where stays run long, not why.

## 03. Does the ranking hold up? (`sql/03_ranking_check.sql`)

- The top 5 stays the same, in the same order, with cutoffs of 300, 500 and 1,000 stays, and without rows averaging over 90 days.
- With a 1,000-stay cutoff, hospital 490 (808 stays) leaves the top 10.
- Without the very long stays, only 6th and 7th place swap. Riley drops from 6,986 to 4,917 extra days, so a small number of very long stays drives much of its total.

## 04. Illnesses behind the extra days (`sql/04_illnesses_at_top_hospitals.sql`)

Top 5 hospitals from query 02, counting only illnesses with 30 or more stays at the hospital.

- Septicemia is the number 1 source of extra days at all four general hospitals: IU Health Methodist 1,608, Ascension St. Vincent 1,529, Southlake 1,091 and IU Health University 861.
- Together that is 5,089 of their 39,815 extra days (about 13%), so no single illness explains most of the problem.
- Southlake has the most extra days per septicemia stay: 4.49.
- Michiana is different: depressive disorders (4,414) and impulse control disorders (3,512) make up about 98% of its 8,125 extra days.

## 05. Extra days by payer group (`sql/05_payer_groups_at_top_hospitals.sql`)

Each payer group is compared with its own state average (version B), because Medicare Advantage patients are mostly older.

- The four general hospitals run long for almost every private payer group. The exception is Other Commercial at IU Health Methodist, which is at normal (0.02 extra days per stay).
- Medicare Advantage is the largest part: 23,661 of 39,144 extra days (about 60%), from 39% of the stays.
- Southlake's Medicare Advantage stays run 2.43 days over normal. Its other groups are between 0.32 and 0.80.
- Michiana: 187 Medicaid Managed Care stays account for 6,159 of its 8,271 extra days (about 74%).
- Check: comparing with all private patients instead (version A) gives the same main story.
- Limitation: the data has no patient age, so age differences inside a payer group can't be ruled out.

## 06. Medicare Advantage patients stay longer than similar traditional Medicare patients (`sql/06_ma_vs_traditional.sql`)

All Indiana hospitals, same illness and severity, only where both groups have 30 or more stays (603 comparisons).

- Medicare Advantage stays were longer in 467 of 603 comparisons (77%).
- Weighted by number of stays, the gap is 0.37 days per stay, or 64,485 extra days statewide.
- The overall gap before matching was 0.31 days (query 01), so the mix of illnesses and severity doesn't explain it.
- Not yet tested: whether the gap is bigger than chance (see the statistics notebook).
- Limitation: this doesn't show why. The data has no age, discharge destination or approval delays.

## 07. Michiana runs at twice the expected days, even against other mental health hospitals (`sql/07_mental_health_hospitals.sql`)

Mental health hospitals = 90% or more of private stays in illness codes 740 to 776, with 500 or more private stays (7 hospitals). Counts their mental health stays only.

- Michiana used 16,161 days when 8,036 were expected (ratio 2.01).
- The other six range from 0.78 to 1.21, and together they are at 1.01, so being a mental health hospital doesn't explain Michiana's gap.
- 1.00 means the state average for the same illness and severity.
- Limitation: Michiana may offer longer programs or treat a different age group. The data can't show this, so it is a place to look first, not proof of a problem.

## 08. Base table for the dashboard (`sql/08_powerbi_base_table.sql`)

No finding here. This table feeds the Power BI dashboard, with one row per hospital, payer group and illness.

- 50,607 rows, 486,858 stays and 2,364,658 actual days, which matches the totals used in query 02.
- It holds raw totals only. Ratios are calculated in Power BI, so they stay correct when someone filters.

## 09. The top five hold up without shaky averages (`sql/09_ranking_without_small_averages.sql`)

Some normal stays are based on fewer than 30 stays, so one hospital could be compared mostly with itself. This query leaves those averages out.

- The same five hospitals stay on top. Michiana (8,125 extra days) and IU Health University (7,916) swap 4th and 5th place.
- The biggest change among the top five is IU Health University, from 8,458 to 7,916 extra days.
- So the ranking doesn't depend on small, unreliable averages.

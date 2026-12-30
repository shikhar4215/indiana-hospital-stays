-- Query 15: Does the first call change with the plans an insurer sells?
-- An insurer that only sells Medicaid shouldn't pick a hospital because of its
-- Medicare Advantage patients. So this makes the pick again for all seven mixes
-- of the three kinds of plan. Uses 2025 only. Severity 0 is left out.
-- Uses stays and hospital_places. Notebook 06 loads hospital_places.

-- Step 1: the seven mixes. 1 = this insurer sells that kind of plan, 0 = it doesn't.
WITH mixes AS (
    SELECT 1 AS MIX_NO, 'All three' AS PLANS_SOLD, 1 AS MA, 1 AS MEDICAID, 1 AS COMMERCIAL
    UNION ALL SELECT 2, 'Medicare Advantage only', 1, 0, 0
    UNION ALL SELECT 3, 'Medicaid only', 0, 1, 0
    UNION ALL SELECT 4, 'Commercial only', 0, 0, 1
    UNION ALL SELECT 5, 'Medicare Advantage + Medicaid', 1, 1, 0
    UNION ALL SELECT 6, 'Medicare Advantage + Commercial', 1, 0, 1
    UNION ALL SELECT 7, 'Medicaid + Commercial', 0, 1, 1
),
-- Step 2: give every mix its own copy of the stays it covers.
-- One Medicare Advantage stay lands in mixes 1, 2, 5 and 6, once in each.
mix_stays AS (
    SELECT m.MIX_NO,
           m.PLANS_SOLD,
           s.HOSPITAL_ID,
           s.APRDRG,
           s.SEVERITY,
           s.PATS AS STAYS,
           s.TD AS DAYS
    FROM stays s
    JOIN mixes m
      ON (s.PAYOR1 = '2' AND m.MA = 1)                  -- Medicare Advantage
      OR (s.PAYOR1 IN ('4', '5') AND m.MEDICAID = 1)    -- Medicaid Managed Care, HIP
      OR (s.PAYOR1 IN ('7', '8') AND m.COMMERCIAL = 1)  -- Anthem, Other Commercial
    WHERE s.NO_SEVERITY = 0 AND s.PRIVATE_INSURER = 1
),
-- Step 3: the normal stay for each illness and severity, inside each mix.
-- A Medicaid-only insurer is compared with Medicaid stays, nobody else's.
normal AS (
    SELECT MIX_NO,
           APRDRG,
           SEVERITY,
           SUM(DAYS) / SUM(STAYS) AS NORMAL_STAY
    FROM mix_stays
    GROUP BY MIX_NO, APRDRG, SEVERITY
),
-- Step 4: each hospital's totals inside each mix. 500+ stays, as in query 02.
hospital_stays AS (
    SELECT ms.MIX_NO,
           ms.PLANS_SOLD,
           ms.HOSPITAL_ID,
           SUM(ms.STAYS) AS TOTAL_STAYS,
           SUM(ms.DAYS) AS ACTUAL_DAYS,
           SUM(ms.STAYS * n.NORMAL_STAY) AS EXPECTED_DAYS,
           SUM(ms.DAYS) - SUM(ms.STAYS * n.NORMAL_STAY) AS EXTRA_DAYS
    FROM mix_stays ms
    JOIN normal n
      ON n.MIX_NO = ms.MIX_NO
     AND n.APRDRG = ms.APRDRG
     AND n.SEVERITY = ms.SEVERITY
    GROUP BY ms.MIX_NO, ms.PLANS_SOLD, ms.HOSPITAL_ID
    HAVING SUM(ms.STAYS) >= 500
),
-- Step 5: the rule, part one. Rank the general hospitals by total extra days,
-- so the shortlist only holds hospitals where the problem is big.
by_total AS (
    SELECT hs.*,
           p.SHORT_NAME,
           RANK() OVER (PARTITION BY hs.MIX_NO ORDER BY hs.EXTRA_DAYS DESC) AS RN_TOTAL
    FROM hospital_stays hs
    JOIN hospital_places p ON p.HOSPITAL_ID = hs.HOSPITAL_ID
    WHERE p.HOSPITAL_TYPE = 'General'
),
-- Step 6: the rule, part two. Inside that top five, rank by extra days per stay.
-- LEAD looks one row down the ranking, so the winner's row also shows the runner-up.
by_stay AS (
    SELECT t.*,
           t.EXTRA_DAYS / t.TOTAL_STAYS AS EXTRA_PER_STAY,
           RANK() OVER per_stay AS RN_PER_STAY,
           LEAD(t.SHORT_NAME) OVER per_stay AS RUNNER_UP,
           LEAD(t.EXTRA_DAYS / t.TOTAL_STAYS) OVER per_stay AS RUNNER_UP_PER_STAY
    FROM by_total t
    WHERE t.RN_TOTAL <= 5
    -- The three window functions above share this one ordering.
    WINDOW per_stay AS (PARTITION BY t.MIX_NO ORDER BY t.EXTRA_DAYS / t.TOTAL_STAYS DESC)
)
-- Step 7: one row per mix, the hospital to call first.
SELECT PLANS_SOLD,
       SHORT_NAME AS CALL_FIRST,
       TOTAL_STAYS,
       ROUND(ACTUAL_DAYS / TOTAL_STAYS, 2) AS ACTUAL_STAY,
       ROUND(EXPECTED_DAYS / TOTAL_STAYS, 2) AS EXPECTED_STAY,
       ROUND(EXTRA_PER_STAY, 2) AS EXTRA_PER_STAY,
       ROUND(EXTRA_DAYS, 0) AS EXTRA_DAYS,
       RUNNER_UP,
       ROUND(RUNNER_UP_PER_STAY, 2) AS RUNNER_UP_PER_STAY
FROM by_stay
WHERE RN_PER_STAY = 1
ORDER BY MIX_NO;

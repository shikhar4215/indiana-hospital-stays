-- Query 07: Does Michiana stand out among mental health hospitals?
-- Rule: 90%+ of private stays are mental health or addiction (codes 740-776).
-- Private insurer stays only. Severity 0 is left out.

-- Step 1: the normal stay for each illness and severity, across the state.
-- No hospital here, so nobody is compared with themselves.
WITH normal AS (
    SELECT APRDRG,
           SEVERITY,
           SUM(TD) / SUM(PATS) AS NORMAL_STAY
    FROM stays
    WHERE NO_SEVERITY = 0 AND PRIVATE_INSURER = 1
    GROUP BY APRDRG, SEVERITY
),
-- Step 2: all private stays at each hospital, used for the share.
td AS (
    SELECT s.HOSPITAL_ID,
           h.Hospital_Name,
           SUM(s.PATS) AS TOTAL_STAYS
    FROM stays s
    LEFT JOIN hospitals h ON h.Hospital_ID = s.HOSPITAL_ID
    WHERE s.NO_SEVERITY = 0 AND s.PRIVATE_INSURER = 1
    GROUP BY s.HOSPITAL_ID, h.Hospital_Name
)
-- Step 3: actual vs expected days for mental health stays.
SELECT s.HOSPITAL_ID,
       t.Hospital_Name,
       t.TOTAL_STAYS,
       SUM(s.PATS) AS MH_STAYS,
       ROUND(SUM(s.PATS) / t.TOTAL_STAYS, 4) AS MH_SHARE,
       SUM(s.TD) AS ACTUAL_DAYS,
       -- Each row's stays x the state's normal stay, then added up.
       ROUND(SUM(s.PATS * n.NORMAL_STAY), 0) AS EXPECTED_DAYS,
       ROUND(SUM(s.TD) - SUM(s.PATS * n.NORMAL_STAY), 0) AS EXTRA_DAYS,
       -- 1.00 = normal. 1.20 = 20% more days than expected.
       ROUND(SUM(s.TD) / SUM(s.PATS * n.NORMAL_STAY), 2) AS RATIO
FROM stays s
JOIN td t
  ON t.HOSPITAL_ID = s.HOSPITAL_ID
-- Match on illness AND severity, so each row gets exactly one normal stay.
JOIN normal n
  ON n.APRDRG = s.APRDRG
 AND n.SEVERITY = s.SEVERITY
-- CAST turns the text code into a number, so BETWEEN works properly.
WHERE CAST(s.APRDRG AS UNSIGNED) BETWEEN 740 AND 776
  AND s.NO_SEVERITY = 0
  AND s.PRIVATE_INSURER = 1
  AND t.TOTAL_STAYS >= 500
GROUP BY s.HOSPITAL_ID, t.Hospital_Name, t.TOTAL_STAYS
-- Keep only hospitals where 90%+ of private stays are mental health.
HAVING SUM(s.PATS) / t.TOTAL_STAYS >= 0.90
ORDER BY RATIO DESC;
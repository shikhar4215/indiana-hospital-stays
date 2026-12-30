-- Query 13: Does Southlake run long every year, and did Northlake really improve?
-- Same method as query 02, worked out separately for each year from 2021 to 2025.
-- Private insurer stays only. Severity 0 is left out.
-- Uses stays_all and hospital_places. Notebook 06 loads both.

-- Step 1: the normal stay for each illness and severity, one set per year.
-- A 2021 stay is only ever compared with other 2021 stays.
WITH normal AS (
    SELECT YEAR,
           APRDRG,
           SEVERITY,
           SUM(TD) / SUM(PATS) AS NORMAL_STAY
    FROM stays_all
    WHERE NO_SEVERITY = 0 AND PRIVATE_INSURER = 1
    GROUP BY YEAR, APRDRG, SEVERITY
),
-- Step 2: each hospital's stays, actual days and expected days, per year.
hospital_years AS (
    SELECT s.YEAR,
           s.HOSPITAL_ID,
           SUM(s.PATS) AS TOTAL_STAYS,
           SUM(s.TD) AS ACTUAL_DAYS,
           -- Each row's stays x that year's normal stay, then added up.
           SUM(s.PATS * n.NORMAL_STAY) AS EXPECTED_DAYS
    FROM stays_all s
    -- YEAR is part of the match. Without it, every stay would match five
    -- normal stays, one for each year, and be counted five times.
    JOIN normal n
      ON n.YEAR = s.YEAR
     AND n.APRDRG = s.APRDRG
     AND n.SEVERITY = s.SEVERITY
    WHERE s.NO_SEVERITY = 0 AND s.PRIVATE_INSURER = 1
    GROUP BY s.YEAR, s.HOSPITAL_ID
),
-- Step 3: rank the general hospitals inside each year, longest per stay first.
-- Only hospitals with 500+ private insurer stays that year.
ranked AS (
    SELECT hy.YEAR,
           hy.HOSPITAL_ID,
           p.SHORT_NAME,
           hy.TOTAL_STAYS,
           hy.ACTUAL_DAYS,
           hy.EXPECTED_DAYS,
           (hy.ACTUAL_DAYS - hy.EXPECTED_DAYS) / hy.TOTAL_STAYS AS EXTRA_PER_STAY,
           -- PARTITION BY YEAR starts the ranking again at 1 for each year.
           RANK() OVER (PARTITION BY hy.YEAR
                        ORDER BY (hy.ACTUAL_DAYS - hy.EXPECTED_DAYS) / hy.TOTAL_STAYS DESC) AS RN,
           COUNT(*) OVER (PARTITION BY hy.YEAR) AS HOSPITALS_RANKED
    FROM hospital_years hy
    JOIN hospital_places p ON p.HOSPITAL_ID = hy.HOSPITAL_ID
    WHERE hy.TOTAL_STAYS >= 500
      AND p.HOSPITAL_TYPE = 'General'
)
-- Step 4: keep the two Methodist Hospitals campuses, 49 Southlake and 38 Northlake.
-- This filter comes after the ranking, so RN still means "out of every hospital".
SELECT r.YEAR,
       r.HOSPITAL_ID,
       r.SHORT_NAME,
       r.TOTAL_STAYS,
       ROUND(r.ACTUAL_DAYS / r.TOTAL_STAYS, 2) AS ACTUAL_STAY,
       ROUND(r.EXPECTED_DAYS / r.TOTAL_STAYS, 2) AS EXPECTED_STAY,
       ROUND(r.ACTUAL_DAYS - r.EXPECTED_DAYS, 0) AS EXTRA_DAYS,
       ROUND(r.EXTRA_PER_STAY, 2) AS EXTRA_PER_STAY,
       r.RN,
       r.HOSPITALS_RANKED,
       -- How far each campus has moved since its first year in the list.
       ROUND(r.EXTRA_PER_STAY
             - FIRST_VALUE(r.EXTRA_PER_STAY) OVER (PARTITION BY r.HOSPITAL_ID ORDER BY r.YEAR), 2) AS CHANGE_SINCE_2021,
       -- Days this campus would save in a year by running at Northlake's level.
       ROUND((r.EXTRA_PER_STAY - n.EXTRA_PER_STAY) * r.TOTAL_STAYS, 0) AS DAYS_ABOVE_NORTHLAKE,
       -- The same number as beds: one bed kept full all year is 365 days.
       ROUND((r.EXTRA_PER_STAY - n.EXTRA_PER_STAY) * r.TOTAL_STAYS / 365, 1) AS BEDS_ABOVE_NORTHLAKE
FROM ranked r
-- Put Northlake's row for the same year next to each campus.
JOIN ranked n
  ON n.YEAR = r.YEAR
 AND n.HOSPITAL_ID = '38'
WHERE r.HOSPITAL_ID IN ('49', '38')
ORDER BY r.SHORT_NAME DESC, r.YEAR;

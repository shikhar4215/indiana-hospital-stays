-- Query 14: Do Medicare Advantage patients stay longer inside the same hospital?
-- Query 06 found a gap across the whole state. That could just mean Medicare
-- Advantage patients go to slower hospitals. So here each stay is only compared
-- with stays in the SAME hospital, with the same illness and the same severity.
-- PAYOR1 1 = Traditional Medicare, 2 = Medicare Advantage. Severity 0 is left out.
-- Uses stays_all and hospital_places. Notebook 06 loads both.

-- Step 1: put the two kinds of Medicare side by side.
-- One row = one hospital, one illness and one severity, in one year.
-- The JOIN only keeps groups where the hospital treated both kinds of patient.
WITH matched AS (
    SELECT ma.YEAR,
           ma.HOSPITAL_ID,
           ma.PATS AS MA_STAYS,
           ma.TD AS MA_DAYS,
           tm.PATS AS TM_STAYS,
           -- The days these Medicare Advantage patients would have used if they
           -- had stayed as long as the matching Traditional Medicare patients.
           ma.PATS * tm.TD / tm.PATS AS MA_DAYS_AT_TM_LENGTH
    FROM stays_all ma
    JOIN stays_all tm
      ON tm.YEAR = ma.YEAR
     AND tm.HOSPITAL_ID = ma.HOSPITAL_ID
     AND tm.APRDRG = ma.APRDRG
     AND tm.SEVERITY = ma.SEVERITY
    WHERE ma.PAYOR1 = '2'
      AND tm.PAYOR1 = '1'
      AND ma.NO_SEVERITY = 0
),
-- Step 2: add the matched groups up to one row per hospital and year.
hospital_gap AS (
    SELECT YEAR,
           HOSPITAL_ID,
           SUM(MA_STAYS) AS MA_STAYS,
           SUM(TM_STAYS) AS TM_STAYS,
           SUM(MA_DAYS) - SUM(MA_DAYS_AT_TM_LENGTH) AS EXTRA_MA_DAYS,
           -- Total / total, so a big group counts for more than a small one.
           (SUM(MA_DAYS) - SUM(MA_DAYS_AT_TM_LENGTH)) / SUM(MA_STAYS) AS GAP_PER_STAY
    FROM matched
    GROUP BY YEAR, HOSPITAL_ID
    -- Enough patients of both kinds to trust the comparison.
    HAVING SUM(MA_STAYS) >= 500 AND SUM(TM_STAYS) >= 300
),
-- Step 3: the state's normal stay for Traditional Medicare patients.
-- This is one fixed yardstick that both kinds of patient can be held against.
normal_tm AS (
    SELECT YEAR,
           APRDRG,
           SEVERITY,
           SUM(TD) / SUM(PATS) AS NORMAL_STAY
    FROM stays_all
    WHERE NO_SEVERITY = 0 AND PAYOR1 = '1'
    GROUP BY YEAR, APRDRG, SEVERITY
),
-- Step 4: how far each kind of patient runs over that yardstick, per hospital.
-- If Traditional Medicare patients run over too, part of it is the hospital.
against_state AS (
    SELECT s.YEAR,
           s.HOSPITAL_ID,
           SUM(CASE WHEN s.PAYOR1 = '1' THEN s.TD - s.PATS * n.NORMAL_STAY END)
             / SUM(CASE WHEN s.PAYOR1 = '1' THEN s.PATS END) AS TM_OVER_STATE,
           SUM(CASE WHEN s.PAYOR1 = '2' THEN s.TD - s.PATS * n.NORMAL_STAY END)
             / SUM(CASE WHEN s.PAYOR1 = '2' THEN s.PATS END) AS MA_OVER_STATE
    FROM stays_all s
    JOIN normal_tm n
      ON n.YEAR = s.YEAR
     AND n.APRDRG = s.APRDRG
     AND n.SEVERITY = s.SEVERITY
    WHERE s.PAYOR1 IN ('1', '2')
      AND s.NO_SEVERITY = 0
    GROUP BY s.YEAR, s.HOSPITAL_ID
)
-- Step 5: rank the hospitals inside each year, widest gap first.
SELECT g.YEAR,
       g.HOSPITAL_ID,
       p.SHORT_NAME,
       g.MA_STAYS,
       g.TM_STAYS,
       ROUND(g.EXTRA_MA_DAYS, 0) AS EXTRA_MA_DAYS,
       ROUND(g.GAP_PER_STAY, 2) AS GAP_PER_STAY,
       RANK() OVER (PARTITION BY g.YEAR ORDER BY g.GAP_PER_STAY DESC) AS RN,
       -- At how many hospitals is the gap above zero? (a true comparison counts as 1)
       SUM(g.GAP_PER_STAY > 0) OVER (PARTITION BY g.YEAR) AS HOSPITALS_LONGER,
       COUNT(*) OVER (PARTITION BY g.YEAR) AS HOSPITALS_COMPARED,
       -- The average gap across these hospitals that year, again total / total.
       ROUND(SUM(g.EXTRA_MA_DAYS) OVER (PARTITION BY g.YEAR)
             / SUM(g.MA_STAYS) OVER (PARTITION BY g.YEAR), 2) AS AVERAGE_GAP,
       ROUND(a.TM_OVER_STATE, 2) AS TM_OVER_STATE,
       ROUND(a.MA_OVER_STATE, 2) AS MA_OVER_STATE
FROM hospital_gap g
JOIN against_state a
  ON a.YEAR = g.YEAR
 AND a.HOSPITAL_ID = g.HOSPITAL_ID
JOIN hospital_places p ON p.HOSPITAL_ID = g.HOSPITAL_ID
ORDER BY g.YEAR DESC, RN;

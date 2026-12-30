-- Query 16: Base table for Power BI, all five years.
-- One row per year + hospital + payer + illness + severity, the same detail as
-- the state's own files, so any filter in Power BI still adds up correctly.
-- Raw totals only. Averages and ratios are worked out in Power BI.
--
-- Expected days = stays x the average stay for the same illness, the same severity
-- and the same year. "Average of whom?" depends on the plans an insurer sells, so
-- there is one expected column for each answer. A measure in Power BI picks the
-- column that fits the plans the viewer has switched on.
--
-- Codes only, no names. The names come from three small lookup tables in Power BI:
-- hospital_places, illness_groups and payer_groups.

-- Step 1: the average stay for each illness and severity, for every mix of plans.
-- Each line adds up the days and stays of one mix, then divides: total / total.
WITH normal AS (
    SELECT YEAR,
           APRDRG,
           SEVERITY,
           -- Everyone in the file, public plans included.
           SUM(TD) / SUM(PATS) AS EVERYONE,
           -- The project's main yardstick: all private insurer stays (query 02).
           SUM(CASE WHEN PAYOR1 IN ('2','4','5','7','8') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('2','4','5','7','8') THEN PATS END) AS ALL_PRIVATE,
           -- Insurers that sell two of the three kinds of plan.
           SUM(CASE WHEN PAYOR1 IN ('2','4','5') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('2','4','5') THEN PATS END) AS MA_MEDICAID,
           SUM(CASE WHEN PAYOR1 IN ('2','7','8') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('2','7','8') THEN PATS END) AS MA_COMMERCIAL,
           SUM(CASE WHEN PAYOR1 IN ('4','5','7','8') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('4','5','7','8') THEN PATS END) AS MEDICAID_COMMERCIAL,
           -- Insurers that sell only one kind.
           SUM(CASE WHEN PAYOR1 = '2' THEN TD END)
             / SUM(CASE WHEN PAYOR1 = '2' THEN PATS END) AS MA_ONLY,
           SUM(CASE WHEN PAYOR1 IN ('4','5') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('4','5') THEN PATS END) AS MEDICAID_ONLY,
           SUM(CASE WHEN PAYOR1 IN ('7','8') THEN TD END)
             / SUM(CASE WHEN PAYOR1 IN ('7','8') THEN PATS END) AS COMMERCIAL_ONLY
    FROM stays_all
    WHERE NO_SEVERITY = 0
    GROUP BY YEAR, APRDRG, SEVERITY
),
-- Step 2: the average stay inside each single payer group, as in query 05.
normal_payer AS (
    SELECT YEAR,
           PAYOR1,
           APRDRG,
           SEVERITY,
           SUM(TD) / SUM(PATS) AS SAME_PAYER
    FROM stays_all
    WHERE NO_SEVERITY = 0
    GROUP BY YEAR, PAYOR1, APRDRG, SEVERITY
)
-- Step 3: every row of the file, with its expected days next to its actual days.
SELECT s.YEAR,
       s.HOSPITAL_ID,
       s.PAYOR1,
       s.APRDRG,
       s.SEVERITY,
       s.PATS AS STAYS,
       s.TD AS ACTUAL_DAYS,
       s.PATS * n.EVERYONE AS EXP_EVERYONE,
       -- The columns below stay empty for plans that are not in that mix.
       CASE WHEN s.PRIVATE_INSURER = 1 THEN s.PATS * n.ALL_PRIVATE END AS EXP_ALL_PRIVATE,
       CASE WHEN s.PAYOR1 IN ('2','4','5') THEN s.PATS * n.MA_MEDICAID END AS EXP_MA_MEDICAID,
       CASE WHEN s.PAYOR1 IN ('2','7','8') THEN s.PATS * n.MA_COMMERCIAL END AS EXP_MA_COMMERCIAL,
       CASE WHEN s.PAYOR1 IN ('4','5','7','8') THEN s.PATS * n.MEDICAID_COMMERCIAL END AS EXP_MEDICAID_COMMERCIAL,
       -- One column is enough for the three single kinds, because every stay
       -- belongs to exactly one of them.
       CASE WHEN s.PAYOR1 = '2' THEN s.PATS * n.MA_ONLY
            WHEN s.PAYOR1 IN ('4','5') THEN s.PATS * n.MEDICAID_ONLY
            WHEN s.PAYOR1 IN ('7','8') THEN s.PATS * n.COMMERCIAL_ONLY END AS EXP_OWN_KIND,
       s.PATS * np.SAME_PAYER AS EXP_SAME_PAYER,
       -- Medicare Advantage rows only: the days these patients would have used at the
       -- length of Traditional Medicare patients in the same hospital (query 14).
       CASE WHEN s.PAYOR1 = '2' THEN s.PATS * tm.TD / tm.PATS END AS EXP_AT_TM_HERE
FROM stays_all s
-- LEFT JOIN keeps the severity 0 rows. They have no expected days, but their stays
-- and days still count, so the grand totals match the state's files.
LEFT JOIN normal n
  ON n.YEAR = s.YEAR
 AND n.APRDRG = s.APRDRG
 AND n.SEVERITY = s.SEVERITY
LEFT JOIN normal_payer np
  ON np.YEAR = s.YEAR
 AND np.PAYOR1 = s.PAYOR1
 AND np.APRDRG = s.APRDRG
 AND np.SEVERITY = s.SEVERITY
-- The Traditional Medicare row for the same hospital, illness, severity and year.
LEFT JOIN stays_all tm
  ON tm.YEAR = s.YEAR
 AND tm.HOSPITAL_ID = s.HOSPITAL_ID
 AND tm.PAYOR1 = '1'
 AND tm.APRDRG = s.APRDRG
 AND tm.SEVERITY = s.SEVERITY
 AND tm.NO_SEVERITY = 0;

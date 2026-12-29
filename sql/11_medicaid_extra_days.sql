-- Query 11: Which hospitals have the most extra days for Medicaid patients?
-- Same ranking as query 02, but only for private plans that run Medicaid:
-- 4 = Medicaid Managed Care, 5 = Medicaid HIP.


WITH normal AS(
	SELECT 
    APRDRG,
    SEVERITY,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY
	FROM stays
    WHERE NO_SEVERITY=0 AND (PAYOR1='4' OR PAYOR1='5') -- Same filter in both steps, so Medicaid is compared with Medicaid.
    GROUP BY APRDRG,SEVERITY
),
-- Step 2: each hospital's stays, actual days and expected days.
hospital_stays AS
(SELECT 
	s.HOSPITAL_ID,
    SUM(s.PATS) TOTAL_STAYS,
    SUM(s.TD) ACTUAL_DAYS,
    SUM(s.PATS*n.NORMAL_STAY) AS EXPECTED_DAYS,
    SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY) EXTRA_DAYS  
FROM stays s JOIN normal n ON s.APRDRG=n.APRDRG AND s.SEVERITY=n.SEVERITY
WHERE s.NO_SEVERITY=0 AND (s.PAYOR1='4' OR S.PAYOR1='5') -- Same filter in both steps, so Medicaid is compared with Medicaid.
GROUP BY s.HOSPITAL_ID)
-- Step 3: rank hospitals by extra days (actual - expected).
-- Only hospitals with 500+ private insurer stays, so small numbers don't mislead us.
SELECT 
hs.HOSPITAL_ID,
h.Hospital_Name,
hs.TOTAL_STAYS,
hs.ACTUAL_DAYS,
ROUND(hs.EXPECTED_DAYS,0) AS EXPECTED_DAYS,
ROUND(hs.EXTRA_DAYS) AS EXTRA_DAYS,-- Total extra days shows the size of the problem.
ROUND(hs.EXTRA_DAYS/hs.TOTAL_STAYS,2) AS EXTRA_PER_STAY, -- Extra days per stay: how far over normal a typical stay runs, 
RANK() OVER(ORDER BY hs.EXTRA_DAYS DESC) AS RN 
FROM hospital_stays hs LEFT JOIN hospitals h 
ON hs.HOSPITAL_ID=h.Hospital_ID WHERE hs.TOTAL_STAYS>=500 ORDER BY RN 

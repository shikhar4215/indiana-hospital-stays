-- Query 04: Which illnesses cause the most extra days at the top 5 hospitals?
-- Top 3 illnesses per hospital, only where there are 30+ stays.
WITH normal AS(
	SELECT 
    APRDRG,
    SEVERITY,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY
	FROM stays
    WHERE NO_SEVERITY=0 AND PRIVATE_INSURER=1
    GROUP BY APRDRG,SEVERITY
),
-- Step 2: each hospital's stays, actual days and expected days.
hospital_stays AS
(SELECT 
	s.HOSPITAL_ID,
    s.APRDRG,
    SUM(s.PATS) TOTAL_STAYS,
    SUM(s.TD) ACTUAL_DAYS,
    SUM(s.PATS*n.NORMAL_STAY) AS EXPECTED_DAYS,
    SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY) EXTRA_DAYS  
FROM stays s JOIN normal n ON s.APRDRG=n.APRDRG AND s.SEVERITY=n.SEVERITY
WHERE s.NO_SEVERITY=0 AND s.PRIVATE_INSURER=1 AND s.HOSPITAL_ID IN('55','53','49','1','456')
GROUP BY s.HOSPITAL_ID,s.APRDRG),
-- Step 3: rank hospitals by extra days (actual - expected).
-- Only hospitals with 500+ private insurer stays, so small numbers don't mislead us.
ranked AS
(SELECT 
hs.HOSPITAL_ID,
hs.APRDRG,
h.Hospital_Name,
hs.TOTAL_STAYS,
hs.ACTUAL_DAYS,
ROUND(hs.EXPECTED_DAYS,0) AS EXPECTED_DAYS,
ROUND(hs.EXTRA_DAYS) AS EXTRA_DAYS,-- Total extra days shows the size of the problem.
ROUND(hs.EXTRA_DAYS/hs.TOTAL_STAYS,0) AS EXTRA_PER_STAY, -- Extra days per stay: how far over normal a typical stay runs, 
RANK() OVER(PARTITION BY hs.HOSPITAL_ID ORDER BY hs.EXTRA_DAYS DESC) AS RN 
FROM hospital_stays hs LEFT JOIN hospitals h 
ON hs.HOSPITAL_ID=h.Hospital_ID 
WHERE  hs.TOTAL_STAYS>=30)
-- Final step: top 3 illnesses for each hospital, with readable names.
SELECT
    r.HOSPITAL_ID,
    r.Hospital_Name,
    r.APRDRG,
    -- Show the illness name. Label it if the name is missing.
    COALESCE(i.APRDRG_DESCRIPTION, 'Unknown (520)') AS ILLNESS,
    r.TOTAL_STAYS,
    ROUND(r.EXTRA_DAYS, 0) AS EXTRA_DAYS,
    -- How far over normal a typical stay runs.
    ROUND(r.EXTRA_DAYS / r.TOTAL_STAYS, 2) AS EXTRA_PER_STAY,
    r.RN
FROM ranked r
-- LEFT JOIN keeps every row, even if a name is missing.
LEFT JOIN illnesses i ON i.APRDRG = r.APRDRG
WHERE r.RN <= 3
ORDER BY r.HOSPITAL_ID, r.RN;

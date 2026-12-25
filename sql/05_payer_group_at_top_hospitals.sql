-- Query 05, Version A: Do the top 5 hospitals run long for every private payer group?
-- One row per hospital and payer group. Private insurer stays only.
-- "Normal" is still the state average for the same illness and severity.

WITH normal AS(
	SELECT 
    APRDRG,
    SEVERITY,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY
	FROM stays
    WHERE NO_SEVERITY=0 AND PRIVATE_INSURER=1
    GROUP BY APRDRG,SEVERITY
)
-- Step 2: each hospital's stays, actual days and expected days.
SELECT 
	s.HOSPITAL_ID,
    h.Hospital_Name,
    s.PAYER_NAME,
    SUM(s.PATS) TOTAL_STAYS,
    SUM(s.TD) ACTUAL_DAYS,
    SUM(s.PATS*n.NORMAL_STAY) AS EXPECTED_DAYS,
    SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY) EXTRA_DAYS,
    ROUND((SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY))/SUM(s.PATS),2) AS EXTRA_PER_STAY
FROM stays s JOIN normal n ON s.APRDRG=n.APRDRG AND s.SEVERITY=n.SEVERITY
LEFT JOIN hospitals h ON s.HOSPITAL_ID=h.Hospital_ID
WHERE s.NO_SEVERITY=0 AND s.PRIVATE_INSURER=1 AND s.HOSPITAL_ID IN('55','53','49','1','456')
GROUP BY s.HOSPITAL_ID,h.Hospital_Name,s.PAYER_NAME
ORDER BY s.HOSPITAL_ID,EXTRA_PER_STAY DESC;

-- Query 05, version B: compare each payer group with ITS OWN state average.
-- Medicare Advantage patients are older, so they are compared with
-- other Medicare Advantage patients, not with all private patients.
WITH normal AS(
	SELECT 
    APRDRG,
    SEVERITY,
    PAYER_NAME,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY
	FROM stays
    WHERE NO_SEVERITY=0 AND PRIVATE_INSURER=1
    GROUP BY APRDRG,SEVERITY,PAYER_NAME
)
-- Step 2: each hospital's stays, actual days and expected days.
SELECT 
	s.HOSPITAL_ID,
    h.Hospital_Name,
    s.PAYER_NAME,
    SUM(s.PATS) TOTAL_STAYS,
    SUM(s.TD) ACTUAL_DAYS,
    ROUND(SUM(s.PATS*n.NORMAL_STAY),2) AS EXPECTED_DAYS,
    ROUND(SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY),2) EXTRA_DAYS,
    ROUND((SUM(s.TD) - SUM(s.PATS*n.NORMAL_STAY))/SUM(s.PATS),2) AS EXTRA_PER_STAY
FROM stays s JOIN normal n 
ON s.APRDRG=n.APRDRG AND s.SEVERITY=n.SEVERITY AND s.PAYER_NAME=n.PAYER_NAME
LEFT JOIN hospitals h ON s.HOSPITAL_ID=h.Hospital_ID
WHERE s.NO_SEVERITY=0 AND s.PRIVATE_INSURER=1 AND s.HOSPITAL_ID IN('55','53','49','1','456')
GROUP BY s.HOSPITAL_ID,h.Hospital_Name,s.PAYER_NAME
ORDER BY s.HOSPITAL_ID,EXTRA_PER_STAY DESC

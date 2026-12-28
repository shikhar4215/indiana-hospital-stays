-- Query 08: Base table for Power BI.
-- One row per hospital + payer group + illness.
-- Raw totals only. Ratios are calculated in Power BI, so filters stay correct.
-- Private insurer stays only. Severity 0 is left out.
-- Adds up every row of the base table to check it against query 02.
SELECT SUM(TOTAL_STAYS)         AS TOTAL_STAYS,     -- should be 486,858
       SUM(ACTUAL_DAYS)   AS TOTAL_ACTUAL,    -- should be 2,364,658
       SUM(EXPECTED_DAYS) AS TOTAL_EXPECTED ,-- your prediction: higher than actual
       -- Same check for the new column. Should be close to 2,364,658.
SUM(EXPECTED_DAYS_SAME_PAYER) AS TOTAL_EXPECTED_SAME_PAYER
FROM (
WITH normal AS(
	SELECT 
    APRDRG,
    SEVERITY,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY
	FROM stays
   WHERE NO_SEVERITY = 0 AND PRIVATE_INSURER = 1
    GROUP BY APRDRG,SEVERITY
),
-- Normal stay for the same illness, severity AND payer group.
-- Used for the payer chart, so older Medicare Advantage patients
-- are compared with other Medicare Advantage patients.
normal_payer AS(
	SELECT 
    APRDRG,
    SEVERITY,
    PAYER_NAME,
    SUM(TD)/SUM(PATS) AS NORMAL_STAY_PAYER
	FROM stays
   WHERE NO_SEVERITY = 0 AND PRIVATE_INSURER = 1
    GROUP BY APRDRG,SEVERITY,PAYER_NAME
)
SELECT 
	s.HOSPITAL_ID,
    h.Hospital_Name,
    s.APRDRG AS ILLNESS_CODE,
    COALESCE(i.APRDRG_DESCRIPTION, 'Unknown (520)') AS ILLNESS_NAME,
	PAYOR1,
    s.PAYER_NAME,
    SUM(s.PATS) TOTAL_STAYS,
    SUM(s.TD) ACTUAL_DAYS,
    SUM(s.PATS*n.NORMAL_STAY) AS EXPECTED_DAYS,
    SUM(s.PATS*np.NORMAL_STAY_PAYER) EXPECTED_DAYS_SAME_PAYER
FROM stays s LEFT JOIN normal n 
ON s.APRDRG=n.APRDRG AND s.SEVERITY=n.SEVERITY
LEFT JOIN hospitals h ON s.HOSPITAL_ID=h.Hospital_ID
LEFT JOIN illnesses i ON s.APRDRG=i.APRDRG
LEFT JOIN normal_payer np ON s.PAYER_NAME=np.PAYER_NAME
WHERE s.NO_SEVERITY = 0 AND s.PRIVATE_INSURER = 1
GROUP BY s.HOSPITAL_ID,h.Hospital_Name,s.APRDRG,i.APRDRG_DESCRIPTION,PAYOR1,
    PAYER_NAME
ORDER BY s.HOSPITAL_ID,s.APRDRG -- Paste your whole query 08 here, without the semicolon at the end.
) AS base;
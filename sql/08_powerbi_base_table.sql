-- Query 08: Base table for Power BI.
-- One row per hospital + payer group + illness.
-- Raw totals only. Ratios are calculated in Power BI, so filters stay correct.
-- Private insurer stays only. Severity 0 is left out.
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
    -- Specialty hospitals keep patients longer by design, so they get a label
-- and are reported separately from general hospitals.
CASE
    -- The 7 mental health hospitals found in query 07.
    WHEN s.HOSPITAL_ID IN ('141','146','153','441','456','458','476') THEN 'Mental health'
    -- 62 is Riley. The doubled '' prints one apostrophe.
    WHEN s.HOSPITAL_ID = '62' THEN 'Children''s'
    -- % on both sides means the word can be anywhere in the name.
    WHEN h.Hospital_Name LIKE '%Rehabilitation%' THEN 'Rehab'
    -- Long-term care hospitals, found by name.
    WHEN h.Hospital_Name LIKE '%Kindred%'
      OR h.Hospital_Name LIKE '%Regency%'
      OR h.Hospital_Name LIKE '%Specialty%' THEN 'Long-term care'
    -- Everything else.
    ELSE 'General'
END AS HOSPITAL_TYPE,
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
LEFT JOIN normal_payer np ON s.PAYER_NAME=np.PAYER_NAME AND s.APRDRG=np.APRDRG AND s.SEVERITY=np.SEVERITY
WHERE s.NO_SEVERITY = 0 AND s.PRIVATE_INSURER = 1
GROUP BY s.HOSPITAL_ID,h.Hospital_Name,s.APRDRG,i.APRDRG_DESCRIPTION,PAYOR1,PAYER_NAME
ORDER BY s.HOSPITAL_ID,s.APRDRG 
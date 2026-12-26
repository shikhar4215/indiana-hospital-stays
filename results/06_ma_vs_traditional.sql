-- Query 06: For the same illness and severity, do Medicare Advantage (2)
-- patients stay longer than traditional Medicare (1) patients?
-- Step 1: stays and days for each group, side by side.
WITH pairs AS
	(SELECT 
		APRDRG,
		SEVERITY,
		SUM(CASE 
			WHEN PAYOR1="1" THEN PATS 
			ELSE 0
		END) TM_STAYS,
	SUM(CASE 
			WHEN PAYOR1="1" THEN TD 
			ELSE 0
		END) TM_DAYS,
		SUM(CASE 
			WHEN PAYOR1="2" THEN PATS 
			ELSE 0
		END) MA_STAYS,
		SUM(CASE 
			WHEN PAYOR1="2" THEN TD 
			ELSE 0
		END) MA_DAYS
	FROM stays 
	WHERE NO_SEVERITY=0 AND (PAYOR1="1" OR PAYOR1="2")
	GROUP BY APRDRG,SEVERITY),
-- Step 2: compare the average stay for the same illness and severity.
-- DIFF above 0 means Medicare Advantage patients stay longer.
-- 30+ stays in both groups, so a few patients can't decide the result.
compared AS
	(SELECT
		APRDRG,
		SEVERITY, 
		ROUND(TM_DAYS/TM_STAYS,2) AVG_TM_STAYS,
		ROUND(MA_DAYS/MA_STAYS,2) AVG_MA_STAYS,
		MA_DAYS/MA_STAYS-TM_DAYS/TM_STAYS DIFF
	FROM pairs 
	WHERE TM_STAYS>=30 AND MA_STAYS>=30 
	ORDER BY DIFF DESC)
-- Step 3: the whole picture in one row.
-- Extra days = how many more days Medicare Advantage patients used than
-- if they had stayed as long as traditional Medicare patients
-- with the same illness and severity.
SELECT 
COUNT(p.APRDRG) AS PAIRS,
SUM(CASE WHEN c.DIFF>0 THEN 1 ELSE 0 END ) AS MA__LONGER,
SUM(CASE WHEN c.DIFF<0 THEN 1 ELSE 0 END ) AS MA__SHORTER,
ROUND(SUM(c.DIFF*p.MA_STAYS),2) AS EXTRA_DAYS,
ROUND(SUM(c.DIFF*p.MA_STAYS)/SUM(MA_STAYS),2) AS EXTRA_PERDAY
FROM pairs p 
JOIN compared c ON c.APRDRG=p.APRDRG AND c.SEVERITY=p.SEVERITY
WHERE p.TM_STAYS>=30 AND p.MA_STAYS>=30


	



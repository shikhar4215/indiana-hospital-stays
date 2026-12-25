-- Query 01: Who pays for Indiana's hospital stays, and whose patients stay longest?
-- One row per payer. Average stay = total days / total stays, not AVG(XD).
-- Check: the stays should add up to 755,994.
SELECT
    PAYER_NAME,
    SUM(TD) AS TOTAL_DAYS, -- Total days spent in hospitals per PAYER_NAME
    SUM(PATS) AS TOTAL_STAYS, -- Total stays per PAYER_NAME
    ROUND(SUM(TD)/SUM(PATS),2) AS  AVERAGE_STAY, -- Average stay per PAYER_NAME 
    ROUND(100*SUM(PATS)/SUM(SUM(PATS)) OVER(),1) AS SHARE_PCT -- Share of all stays: this payer's stays / everyone's stays.
FROM stays
GROUP BY PAYER_NAME
ORDER BY TOTAL_STAYS DESC

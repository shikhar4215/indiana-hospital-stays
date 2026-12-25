-- Check that MySQL holds the same data as pandas.
SELECT 
	SUM(pats),
	COUNT(*),
    SUM(td) 
FROM stays
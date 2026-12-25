# Findings

Every number here comes from a query saved in this repo.

## 01. Who pays for the stays (`sql/01_payer_totals.sql`)

- Medicare Advantage is the largest payer group: 183,681 stays, 24.3% of all stays.
- Its average stay is 5.54 days, compared with 5.23 for Traditional Medicare.
- This doesn't show that Medicare Advantage causes longer stays. Illness and severity aren't compared yet (see query 06).
- Check: stays for all payers add up to 755,994.

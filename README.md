# Indiana Hospital Stays 2025: Where Do Patients Stay Longer Than Expected?

**Status:** in progress. Data cleaning is done and the SQL analysis is next.

## TL;DR

*TBD after the analysis.*

## Business problem

Long hospital stays use up beds and can raise costs. A health insurer can't work with every hospital at once, so it needs to know where to start.

**Main question:** Which Indiana hospitals should a private insurer work with first to shorten long stays, based on extra inpatient days in 2025 compared with the state average for the same illness and severity?

**Sub-questions**

1. Which hospitals have the most extra days, and do they have enough stays to trust the result?
2. At those hospitals, which illnesses account for most of the extra days, and do they have enough patients to trust the result?
3. For the same illness and severity, do Medicare Advantage patients stay longer than traditional Medicare patients, and is the difference bigger than chance?
4. Do the hospitals with the most extra days run long for every private payer group, or only for some?

## Data

**Source:** [Indiana Department of Health, Hospital Discharge Data Files](<https://www.in.gov/health/oda/Indiana%20Hospital%20Discharge%20Data%20Files>), 2025 APR-DRG file. APR-DRG is a system that groups stays by illness and severity.

|                       |                                                                      |
| --------------------- | -------------------------------------------------------------------- |
| One row is            | A group of stays with the same hospital, payer, illness and severity |
| Rows                  | 163,630                                                              |
| Hospital stays        | 755,994                                                              |
| Total days            | 3,740,174                                                            |
| Hospitals             | 152                                                                  |
| Average stay          | 4.95 days (total days ÷ total stays)                                |
| Private insurer stays | 486,957 (64% of all stays)                                           |

**Main columns**

| Column          | Meaning                                 |
| --------------- | --------------------------------------- |
| `HOSPITAL_ID` | Hospital code                           |
| `PAYOR1`      | Main payer code                         |
| `APRDRG`      | Illness group code                      |
| `SEVERITY`    | 1 minor, 2 moderate, 3 major, 4 extreme |
| `PATS`        | Number of stays in the row              |
| `TD`          | Total days                              |
| `XD`          | Average days per stay                   |

**Columns added during cleaning**

| Column              | Meaning                                    |
| ------------------- | ------------------------------------------ |
| `HOSPITAL_NAME`   | Hospital name                              |
| `ILLNESS_NAME`    | Illness group name                         |
| `PAYER_NAME`      | Short payer name                           |
| `PRIVATE_INSURER` | True for payer codes 2, 4, 5, 7 and 8      |
| `NO_SEVERITY`     | True when severity is 0                    |
| `LONG_STAY`       | True when the average stay is over 90 days |

"Private insurer" here means Medicare Advantage, Medicaid managed care, Healthy Indiana Plan (HIP), Anthem commercial and other commercial plans.

## Approach

1. Work out the state average stay for each illness and severity.
2. Use it to get the days each hospital would be expected to have.
3. Extra days = actual days − expected days.
4. Rank only hospitals with at least 500 private insurer stays, then check the ranking again with cutoffs of 300 and 1,000.
5. Check the ranking with and without the very long stays.

This makes the comparison fairer, because a hospital with sicker patients will naturally have longer stays.

## Data checks and cleaning decisions

No rows are deleted, so the totals always match the state's file.

| Issue                                         | Size                              | Decision                                  | Why                                                                                  |
| --------------------------------------------- | --------------------------------- | ----------------------------------------- | ------------------------------------------------------------------------------------ |
| No average charge                             | 35 rows, 51 stays                 | Keep                                      | Their days are recorded, and this project measures days, not charges                 |
| Severity 0                                    | 90 rows, 125 stays                | Flag and leave out of the comparison      | The real illness group isn't known, so there is nothing fair to compare them with    |
| Average stay over 90 days                     | 170 rows, 354 stays               | Keep and flag                             | They could be real. The flag lets me check if a few extreme stays change the ranking |
| Hospitals missing from the 2025 name list     | 16 hospitals, 113,602 stays (15%) | Keep and use names from the 2024 list     | 15 of the 16 belong to IU Health, so dropping them would skew the results            |
| Illness codes missing from the 2025 name list | 7 codes, 748 stays                | Keep and use 2024 names for 6 of them     | The codes still group similar patients. Code 520 is labeled "Unknown (520)"          |
| Payer codes are hard to read                  | All rows                          | Add short names and flag private insurers | The project is about private insurers                                                |

## Key findings

**Recommendation:** start with Medicare Advantage patients at Methodist Hospitals, Southlake Campus. They stay about 2.4 days longer than the state average for the same illness and severity, across 2,824 stays. Insurers with Medicaid plans should also ask Michiana Behavioral Health about its long Medicaid stays.

The data shows where stays run long, not why or what they cost.

See [docs/Findings.md](docs/Findings.md) for every result, with its query and limitations.

## Recommendations

*TBD*

## Dashboard

*TBD*

## Limitations

- The data shows where stays run longer than expected, not why, or what they cost the insurer.
- It covers inpatient stays in Indiana for 2025 only, so it can't show trends.
- Names for 16 hospitals come from the 2024 list. Of the 150 IDs in both lists, 147 had the same name and city, and 3 had a new name in the same city.
- The 90-day flag uses each row's average, so one long stay can be hidden in a row with many short ones.
- Children's and specialty hospitals may treat unusual patients, so comparing them with the state average needs care.

## Tools

Python (pandas) and Jupyter notebooks so far. MySQL and Power BI are planned.

## How to reproduce

1. Clone the repo and open the folder in a terminal.
2. Set up Python (Windows):

```
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
```

3. Download these files into `data/raw/`. They aren't stored in the repo.

| Save as                     | File                                                                                 |
| --------------------------- | ------------------------------------------------------------------------------------ |
| `stays_2025.csv`          | [APR-DRG 2025](<https://www.in.gov/health/oda/files/APR-DRG%202025.csv>)              |
| `illness_codes_2025.csv`  | [APR-DRG ID 2025](<https://www.in.gov/health/oda/files/APR-DRG%20ID%202025.csv>)      |
| `hospitals_2025.csv`      | [Hospital ID 2025](<https://www.in.gov/health/oda/files/HOSPITAL%20ID%202025.csv>)    |
| `payers_2025.csv`         | [Payer ID 2025](<https://www.in.gov/health/oda/files/PAYER%20ID%202025.csv>)          |
| `hospitals_2024.xlsx`     | [Hospital ID 2024](https://www.in.gov/dA/49a8a13d50/Hospital_ID.xlsx?language_id=1)   |
| `illness_codes_2024.xlsx` | [APR-DRG ID 2024](https://www.in.gov/dA/5415bf5398/APRDRG-ID-2024.xlsx?language_id=1) |

4. Create the folder `data/processed/` if it isn't there.
5. Run the notebooks in number order.

## Folder structure

```
indiana-hospital-stays/
├── data/raw/          downloaded files (not in the repo)
├── data/processed/    cleaned data (not in the repo)
├── notebooks/         loading, profiling, cleaning, statistics
├── sql/               one query for each question
├── results/           query outputs
├── docs/              findings and their sources
├── dashboard/         Power BI file
├── images/            dashboard screenshot
├── requirements.txt
└── README.md
```

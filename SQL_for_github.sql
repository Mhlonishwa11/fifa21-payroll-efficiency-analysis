--Made a table with text, for now to store all values
CREATE TABLE public.fifa21_raw (
    player_id text,
    player_name text,
    long_name text,
    photo_url text,
    player_url text,
    nationality text,
    age text,
    player_overall text,
    pot text,
    club text,
    contract text,
    positions text,
    height text,
    weight text,
    preferred_foot text,
    bov text,
    best_position text,
    joined text,
    loan_date_end text,
    value text,
    wage text,
    release_clause text,
    attacking text,
    crossing text,
    finishing text,
    heading_accuracy text,
    short_passing text,
    volleys text,
    skill text,
    dribbling text,
    curve text,
    fk_accuracy text,
    long_passing text,
    ball_control text,
    movement text,
    acceleration text,
    sprint_speed text,
    agility text,
    reactions text,
    balance text,
    power text,
    shot_power text,
    jumping text,
    stamina text,
    strength text,
    long_shots text,
    mentality text,
    aggression text,
    interceptions text,
    positioning text,
    vision text,
    penalties text,
    composure text,
    defending text,
    marking text,
    standing_tackle text,
    sliding_tackle text,
    goalkeeping text,
    gk_diving text,
    gk_handling text,
    gk_kicking text,
    gk_positioning text,
    gk_reflexes text,
    total_stats text,
    base_stats text,
    w_f text,
    sm text,
    a_w text,
    d_w text,
    ir text,
    pac text,
    sho text,
    pas text,
    dri text,
    def text,
    phy text,
    hits text
);


CREATE TABLE public.fifa21_clean AS
WITH parsed AS (
    SELECT
        NULLIF(TRIM(player_id), '')::bigint AS player_id,
        NULLIF(TRIM(player_name), '') AS player_name,
        NULLIF(TRIM(long_name), '') AS long_name,
        NULLIF(TRIM(photo_url), '') AS photo_url,
        NULLIF(TRIM(player_url), '') AS player_url,
        NULLIF(TRIM(nationality), '') AS nationality,
        NULLIF(REGEXP_REPLACE(TRIM(age), '[^0-9]', '', 'g'), '')::int AS age,
        NULLIF(REGEXP_REPLACE(TRIM("player_overall"), '[^0-9]', '', 'g'), '')::int AS overall_rating,
        NULLIF(REGEXP_REPLACE(TRIM(pot), '[^0-9]', '', 'g'), '')::int AS potential_rating,
        NULLIF(TRIM(club), '') AS club,
        NULLIF(TRIM(contract), '') AS contract,
        NULLIF(TRIM(positions), '') AS positions,
        NULLIF(TRIM(best_position), '') AS best_position,
        NULLIF(TRIM(preferred_foot), '') AS preferred_foot,
        NULLIF(TRIM(joined), '') AS joined_date,
        TRIM(value) AS raw_value,
        TRIM(wage) AS raw_wage,
        TRIM(release_clause) AS raw_release_clause,
        NULLIF(TRIM(hits), '') AS hits
    FROM public.fifa21_raw
    WHERE NULLIF(TRIM(player_id), '') IS NOT NULL
)
SELECT
    player_id,
    player_name,
    long_name,
    photo_url,
    player_url,
    nationality,
    age,
    overall_rating,
    potential_rating,
    club,
    contract,
    positions,
    best_position,
    preferred_foot,
    joined_date,
    CASE
        WHEN raw_value IS NULL OR raw_value = '' THEN NULL
        WHEN raw_value ~* 'M$' THEN
            REGEXP_REPLACE(raw_value, '[^0-9.]', '', 'g')::numeric * 1000000
        WHEN raw_value ~* 'K$' THEN
            REGEXP_REPLACE(raw_value, '[^0-9.]', '', 'g')::numeric * 1000
        ELSE
            NULLIF(REGEXP_REPLACE(raw_value, '[^0-9.]', '', 'g'), '')::numeric
    END AS value_eur,
    CASE
        WHEN raw_wage IS NULL OR raw_wage = '' THEN NULL
        WHEN raw_wage ~* 'M$' THEN
            REGEXP_REPLACE(raw_wage, '[^0-9.]', '', 'g')::numeric * 1000000
        WHEN raw_wage ~* 'K$' THEN
            REGEXP_REPLACE(raw_wage, '[^0-9.]', '', 'g')::numeric * 1000
        ELSE
            NULLIF(REGEXP_REPLACE(raw_wage, '[^0-9.]', '', 'g'), '')::numeric
    END AS wage_eur,
    CASE
        WHEN raw_release_clause IS NULL OR raw_release_clause = '' THEN NULL
        WHEN raw_release_clause ~* 'M$' THEN
            REGEXP_REPLACE(raw_release_clause, '[^0-9.]', '', 'g')::numeric * 1000000
        WHEN raw_release_clause ~* 'K$' THEN
            REGEXP_REPLACE(raw_release_clause, '[^0-9.]', '', 'g')::numeric * 1000
        ELSE
            NULLIF(REGEXP_REPLACE(raw_release_clause, '[^0-9.]', '', 'g'), '')::numeric
    END AS release_clause_eur,
    hits
FROM parsed;



--Made the reporting view used with Power BI
CREATE OR REPLACE VIEW public.fifa21_analytics AS
SELECT
    player_id,
    player_name,
    long_name,
    age,
    nationality,
    club,
    positions,
    best_position,
    overall_rating,
    potential_rating,
    value_eur as player_value_eur,
    wage_eur,
    release_clause_eur,
    contract
FROM public.fifa21_clean
WHERE club IS NOT NULL
  AND TRIM(club) <> '';

--Initial club-level discovery: comparing average rating vs. weekly wage bill
SELECT
    TRIM(club) AS club,
    COUNT(*) AS squad_size,
    ROUND(AVG(overall_rating::numeric), 2) AS avg_overall_rating,
    ROUND(AVG(wage_eur::numeric), 2) AS avg_weekly_wage_eur,
    ROUND(SUM(wage_eur::numeric), 2) AS total_weekly_wage_eur
FROM public.fifa21_analytics
GROUP BY TRIM(club)
HAVING COUNT(*) >= 15
ORDER BY total_weekly_wage_eur DESC, avg_overall_rating ASC;


--Global market benchmarks (crosshair thresholds for Power BI scatter plot)
WITH club_metrics AS (
    SELECT
        TRIM(club) AS club,
        COUNT(*) AS squad_size,
        AVG(overall_rating::numeric) AS avg_rating,
        AVG(wage_eur::numeric) AS avg_weekly_wage,
        SUM(wage_eur::numeric) AS total_weekly_wage
    FROM public.fifa21_analytics
    GROUP BY TRIM(club)
    HAVING COUNT(*) >= 15
)
SELECT
    ROUND(AVG(avg_rating), 2) AS market_avg_rating,
    ROUND(AVG(avg_weekly_wage), 2) AS market_avg_weekly_wage,
    ROUND(AVG(total_weekly_wage), 2) AS market_avg_total_wage
FROM club_metrics;

--Club quadrant segmentation (isolating High Wage / Low Rating overspenders)
WITH club_metrics AS (
    SELECT
        TRIM(club) AS club,
        COUNT(*) AS squad_size,
        ROUND(AVG(overall_rating::numeric), 2) AS avg_rating,
        ROUND(AVG(wage_eur::numeric), 2) AS avg_weekly_wage,
        ROUND(SUM(wage_eur::numeric), 2) AS total_weekly_wage
    FROM public.fifa21_analytics
    GROUP BY TRIM(club)
    HAVING COUNT(*) >= 15
),
benchmarks AS (
    SELECT
        AVG(avg_rating) AS bench_rating,
        AVG(avg_weekly_wage) AS bench_wage
    FROM club_metrics
)
SELECT
    cm.club,
    cm.squad_size,
    cm.avg_rating,
    cm.avg_weekly_wage,
    cm.total_weekly_wage,
    CASE
        WHEN cm.avg_weekly_wage >= b.bench_wage AND cm.avg_rating < b.bench_rating THEN 'High Wage / Low Rating (Inefficient)'
        WHEN cm.avg_weekly_wage >= b.bench_wage AND cm.avg_rating >= b.bench_rating THEN 'High Wage / High Rating (Elite)'
        WHEN cm.avg_weekly_wage < b.bench_wage AND cm.avg_rating >= b.bench_rating THEN 'Low Wage / High Rating (Value)'
        ELSE 'Low Wage / Low Rating (Budget)'
    END AS efficiency_quadrant
FROM club_metrics cm
CROSS JOIN benchmarks b
ORDER BY cm.avg_weekly_wage DESC, cm.avg_rating ASC;

--Player wage-share concentration inside overspending squads
SELECT
    club,
    player_name,
    best_position,
    overall_rating::int AS overall_rating,
    wage_eur::numeric AS weekly_wage_eur,
    SUM(wage_eur::numeric) OVER (PARTITION BY club) AS club_total_wage_eur,
    ROUND(
        100.0 * wage_eur::numeric / NULLIF(SUM(wage_eur::numeric) OVER (PARTITION BY club), 0),
        2
    ) AS pct_of_club_wage_bill
FROM public.fifa21_analytics
WHERE club IN (
    'Al Ittihad', 'Al Ahli', 'Rotherham United',
    'Cardiff City', 'Coventry City', 'Sheffield Wednesday',
    'Swansea City', 'Al Shabab'
)
ORDER BY weekly_wage_eur DESC
LIMIT 15;

# Football Club Payroll Efficiency & Squad Valuation Analysis

**Tools:** PostgreSQL (pgAdmin 4) • SQL (CTEs, Window Functions, Views) • Power BI

---

## 1. Business Problem
Professional football clubs spend millions in weekly wages, yet higher payrolls do not always translate into stronger on-pitch squad quality. Using a dataset of **18,979 players across 77 attributes**, this project evaluates club-level payroll efficiency to identify:
- Which clubs are **overpaying for below-average squad ratings** (`High Wage / Low Rating`)
- Which clubs achieve **strong squad ratings on disciplined budgets** (`Low Wage / High Rating`)
- How heavily overspending clubs concentrate their wage bills on a small group of top earners

---

## 2. Data Pipeline & Engineering Workflow
Instead of analyzing raw CSV data directly in a BI tool, I built a structured relational workflow in **PostgreSQL**:

1. **Raw Ingestion (`fifa21_raw`):** Loaded the raw 77-column dataset preserving original string formats (`€`, `K`, `M` currency suffixes, multi-value positions, and unstandardized club strings).
2. **Data Cleaning & Type Casting (`fifa21_clean`):** Standardized player identifiers, converted currency strings into numeric EUR fields (`wage_eur`, `player_value_eur`, `release_clause_eur`), and cast ratings and ages to integers.
3. **Staging & Incident Recovery (`fifa21_stage`):** Simulated/resolved an accidental column overwrite on `club` by building a 29-column tab-delimited staging table and executing a verified `UPDATE ... FROM` join on `player_id`—restoring **100% (18,979 / 18,979)** of club records with zero data loss.
4. **Reporting Layer (`fifa21_analytics`):** Created a clean PostgreSQL view filtering out unattached/free-agent records and exposing analysis-ready metrics directly to **Power BI**.

---

## 3. Key SQL Findings
*(Update the bracketed numbers below with your exact PostgreSQL query outputs)*

- **Market Baseline:** Across clubs with at least 15 registered players, the global benchmark averages **[XX.XX]** overall rating and **€[XX,XXX]** in weekly player wages.
- **Payroll Inefficiency Quadrant:** Clubs such as **Al Ittihad, Al Ahli, and Rotherham United** sit in the **High Wage / Low Rating** quadrant, carrying above-average wage bills while fielding below-average overall squad ratings.
- **Top-Heavy Wage Concentration:** Window-function analysis (`SUM(wage_eur) OVER (PARTITION BY club)`) revealed that top earners inside inefficient clubs consume up to **[XX.X]%** of their squad's entire weekly wage budget, creating severe structural payroll risk.

---

## 4. Power BI Quadrant Dashboard
*(Drag and drop your Power BI scatter-plot screenshot right below this line when editing in GitHub)*

![Club Payroll Efficiency Quadrant](images/payroll_efficiency_dashboard.png)

**Dashboard Highlights:**
- **Four-Quadrant Scatter Plot:** Plots `Average Weekly Wage (€)` against `Average Overall Rating` per club, segmented by dynamic market-average reference lines.
- **Interactive Drill-Down:** Filters by club and efficiency quadrant to inspect individual player contracts, positions, and wage-share percentages.

---

## 5. Actionable Recommendations
1. **Audit Top-Decile Contracts First:** Clubs in the *High Wage / Low Rating* quadrant should cap renewal terms for aging high-earners whose ratings fall below the squad's top tier.
2. **Benchmark Recruitment Against Value Clubs:** Adopt wage-to-rating thresholds modeled on *Low Wage / High Rating* clubs before approving transfer wages.
3. **Enforce Staging Safeguards in Production:** Always validate bulk `UPDATE` operations against an isolated staging table (`player_id` key match + row-count reconciliation) before committing changes to production views.

---

## 6. Repository Structure
```text
├── sql/
│   ├── 01_create_raw_and_clean.sql       # Raw table schema, type casting & cleaning logic
│   ├── 02_analytics_view_and_discovery.sql # Power BI reporting view & initial club discovery
│   ├── 03_staging_and_recovery.sql       # Staging table & 18,979-row club recovery validation
│   └── 04_payroll_efficiency_analysis.sql # Market benchmarks, quadrant segmentation & window functions
├── images/
│   └── payroll_efficiency_dashboard.png  # Power BI quadrant visual export
└── README.md

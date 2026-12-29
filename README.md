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


- **Market Baseline:** Across clubs with at least 15 registered players, the global benchmark averages **[XX.XX]** overall rating and **€[XX,XXX]** in weekly player wages.
- **Payroll Inefficiency Quadrant:** Clubs such as **Al Ittihad, Al Ahli, and Rotherham United** sit in the **High Wage / Low Rating** quadrant, carrying above-average wage bills while fielding below-average overall squad ratings.
- **Top-Heavy Wage Concentration:** Window-function analysis (`SUM(wage_eur) OVER (PARTITION BY club)`) revealed that top earners inside inefficient clubs consume up to **[XX.X]%** of their squad's entire weekly wage budget, creating severe structural payroll risk.

---

## 4. Power BI Quadrant Dashboard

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


![Club payroll dashboard](dashboard.png)




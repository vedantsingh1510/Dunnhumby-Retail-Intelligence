# Dunnhumby Retail Intelligence
### End-to-End Retail Business Analytics, Customer Intelligence & Commercial Performance Analysis

**An integrated retail analytics project built with PostgreSQL, SQL and Microsoft Power BI.**

[Dashboard PDF](dashboard/Dunnhumby%20Retail%20Analytics%20Dashboard.pdf) · [Power BI Template](dashboard/Dunnhumby_Retail_Analytics.pbit) · [SQL Scripts](sql/) · [Dashboard Screenshots](screenshots/)

---

## 1. Project Overview

How can millions of retail transactions be transformed into meaningful commercial intelligence and actionable business insights?

This project investigates that question using the **Dunnhumby – The Complete Journey** retail dataset, developing an end-to-end analytical solution across product performance, customer economics, marketing campaigns, discounts, promotional activity, purchasing associations and customer retention.

The project moves beyond conventional sales reporting. It combines relational data analysis, advanced SQL techniques, customer segmentation, purchasing-behaviour analysis and business intelligence visualisation to examine how sales are distributed, which customer groups contribute the most value, how promotional activity aligns with observed sales, and how household purchasing behaviour evolves over time.

The analytical work was developed in PostgreSQL, with SQL-based analytical outputs integrated into Microsoft Power BI to produce an eight-page interactive dashboard.

**The central objective:** demonstrate the ability to move from transaction-level retail data to structured business analysis, commercially relevant findings and management-oriented reporting.

---

## 2. Project at a Glance

| Dataset Metric | Observed Scale |
|---|---:|
| Total Recorded Sales | **$8.06 Million** |
| Transaction Lines | **2.60 Million** |
| Distinct Baskets | **276,484** |
| Households Analysed | **2,500** |
| Retail Stores | **582** |
| Distinct Products Sold | **92,340+** |
| Observed Reporting Period | **102 Weeks** |
| Promotional Observations | **36.79 Million** |
| Marketing Campaigns | **30** |

*These figures describe the supplied dataset and its observed records. Recorded sales should not be interpreted as audited company-wide revenue or profit.*

---

## 3. Analytical Scope: Eight Business Intelligence Workstreams

The project is organised into eight interconnected dashboard pages, each addressing a distinct business perspective.

### 01: Executive Overview

Consolidates the principal commercial indicators into a management-level view of the retail business.

**Focus areas**
- Total recorded sales and average basket value.
- Four-week revenue trajectory.
- Department-level sales contribution.
- Customer-segment revenue concentration.
- At-risk customer sales exposure.
- Discount-to-sales ratio.
- Promotional deployment compared with observed sales contribution.

### 02: Product & Sales Performance

Investigates the structure and distribution of recorded sales across departments, product categories, brands, stores and reporting periods.

**Focus areas**
- Department and subcategory sales contribution.
- Product-level performance.
- Store-level sales ranking.
- Weekly sales trends.
- National versus private-label brand composition.
- Basket economics and product breadth.

### 03: Customer Segmentation & Spending

Develops an RFM (Recency, Frequency and Monetary Value) segmentation framework to understand household purchasing behaviour and customer-value concentration.

**Focus areas**
- Household-level RFM scoring.
- Customer segment classification.
- Average household spending.
- Purchase frequency and basket intensity.
- Segment-wise sales contribution.
- At-risk customer economics.
- High-value household concentration.

### 04: Marketing Campaign Performance

Evaluates campaign participation, customer targeting coverage and purchasing activity during campaign periods.

**Focus areas**
- Campaign-level sales performance.
- Sales per campaign day.
- Targeting coverage across RFM segments.
- Purchasing-household participation.
- Campaign duration and spending intensity.
- Comparative campaign performance ranking.

### 05: Discount & Coupon Effectiveness

Examines recorded discount composition and coupon redemption behaviour across customer segments.

**Focus areas**
- Total recorded discounts.
- Discount incidence across transaction lines.
- Discount-to-sales ratio.
- Discount funding composition.
- Coupon redemption frequency.
- Coupon adoption and redemption intensity by customer segment.

### 06: Promotional Performance & Growth Opportunities

Analyses promotional deployment patterns and their relationship with observed sales contribution using product-store-week promotional records.

**Focus areas**
- Mailer-only, display-only and combined promotion classifications.
- Promotional deployment share.
- Observed sales contribution.
- Sales incidence by promotional type.
- Observed sales per promotional observation.
- Placement-level scale and productivity comparisons.

### 07: Market Basket & Cross-Selling Analytics

Applies product association and department-affinity analysis to identify purchasing combinations within retail baskets.

**Focus areas**
- Basket-level product deduplication.
- Product-pair generation using SQL self-joins.
- Association-rule ranking.
- Support, directional confidence and lift.
- Department-level purchasing affinity.
- Cross-department purchasing combinations.
- Cross-selling opportunity prioritisation.

### 08: Customer Retention & Lifecycle Analysis

Investigates repeat purchasing, first-observed-purchase cohorts, customer inactivity and household lifecycle behaviour.

**Focus areas**
- Household purchase sequencing.
- First and second observed purchase identification.
- Time-to-second-purchase analysis.
- 28-day repeat-purchase measurement.
- Weekly cohort retention.
- Twelve-week mature-cohort retention.
- Purchase-gap analysis.
- Observed inactivity and historical reactivation behaviour.

---

## 4. Selected Analytical Findings

The following findings illustrate the commercial patterns identified through the analysis.

| Business Dimension | Selected Finding |
|---|---|
| Department Concentration | Grocery accounts for **50.81%** of recorded sales. |
| Brand Composition | National brands contribute **72.23%** of observed brand sales. |
| Customer Value | Champions contribute **45.75%** of recorded sales. |
| At-Risk Customers | At-risk households account for approximately **$1.39M**, representing **17.23%** of recorded sales. |
| Discount Economics | Recorded discounts total approximately **$1.45M**, equivalent to **17.98%** of recorded sales. |
| Campaign Activity | Campaign-window sales total approximately **$2.42M** across the analysed campaign periods. |
| Promotional Patterns | Display + Mailer accounts for **11.45%** of promotional observations and **20.48%** of observed promotional sales. |
| Department Affinity | The strongest observed department association has a lift of approximately **7.40x**. |
| Repeat Purchasing | **81.80%** of eligible households made a second observed purchase within 28 days. |
| Purchase Timing | Median time to second observed purchase is **7 days**. |
| Cohort Retention | Twelve-week mature-cohort retention is **53.46%**. |
| Observed Inactivity | **18.96%** of households meet the selected end-of-period inactivity definition. |

These findings are descriptive indicators derived from the supplied dataset. They identify patterns and potential areas for management investigation; they do not independently establish causality or guaranteed commercial outcomes.

---

## 5. Technical Architecture & Technology Stack

The analytical workflow follows a relational database-to-business-intelligence approach.

**Data Source → PostgreSQL → SQL Analytics → Analytical Views → Power BI → Executive Reporting**

| Technology | Role in the Project |
|---|---|
| PostgreSQL | Relational data storage and analytical processing |
| SQL | Data extraction, transformation, analysis and metric calculation |
| DBeaver | SQL development and database management interface |
| Microsoft Power BI | Interactive dashboard development and visual analytics |
| DAX | Measures and calculated columns for reporting metrics |

### SQL Techniques Applied

- Multi-table joins and relational analysis.
- Common Table Expressions (CTEs).
- Window functions and analytical ranking.
- Conditional aggregation.
- Self-joins for product and department association analysis.
- Distinct basket-level purchasing analysis.
- RFM scoring and household-level aggregation.
- Cohort construction and retention calculations.
- Purchase sequencing and purchase-gap analysis.
- Views and materialized views for reusable analytical outputs.

### Analytical Frameworks

- Recency, Frequency and Monetary (RFM) segmentation.
- Retail basket and purchasing-affinity analysis.
- Association-rule metrics: Support, Confidence and Lift.
- Campaign participation and targeting analysis.
- Promotional deployment and observed sales contribution.
- Customer cohort and lifecycle analytics.

---

## 6. Business Questions Investigated

The analytical workstreams address questions such as:

1. Where is recorded sales value concentrated across departments, products, stores and customer segments?
2. Which customer segments contribute the largest share of observed sales?
3. What is the scale of sales associated with customers classified as at-risk?
4. How are recorded discounts distributed, and which households demonstrate greater coupon engagement?
5. How do campaign-window sales and participation patterns differ across campaigns and customer segments?
6. Which promotional configurations have greater observed sales contribution relative to their deployment share?
7. Which products and departments demonstrate strong purchasing associations?
8. How quickly do households make their second observed purchase?
9. How does purchasing activity evolve across first-observed-purchase cohorts?
10. What proportion of households exhibit more than 28 days of inactivity at the end of the observation period?

---

## 7. Repository Structure

```text
Dunnhumby-Retail-Analytics/
│
├── README.md
│
├── sql/
│   ├── Product & Sales Analysis
│   ├── Customer Segmentation
│   ├── Marketing Campaign Analysis
│   ├── Promotional Analysis
│   ├── Market Basket Analysis
│   └── Customer Retention Analysis
│
├── dashboard/
│   ├── Dunnhumby Retail Analytics Dashboard.pdf
│   └── Dunnhumby_Retail_Analytics.pbit
│
├── screenshots/
│   └── Eight Power BI dashboard page previews
│
└── docs/
    └── Project methodology, KPI definitions,
        data dictionary and analytical limitations
```

The SQL directory currently contains six published analytical scripts. The dashboard presents the eight completed analytical pages. The documentation directory is being developed separately.

---

## 8. Dashboard & Project Deliverables

**Power BI Dashboard — PDF**

A complete eight-page dashboard covering the project's executive overview and seven detailed analytical domains.

[View the eight-page Power BI Dashboard](dashboard/Dunnhumby%20Retail%20Analytics%20Dashboard.pdf)

**Power BI Template — PBIT**

The Power BI report template preserves the report layout, visuals, model definitions and query definitions. Reconnecting to a compatible data source is required to populate the report.

[Explore the Power BI Template](dashboard/Dunnhumby_Retail_Analytics.pbit)

**SQL Analytical Scripts**

The published SQL scripts provide the analytical query work behind the project.

[Explore SQL Scripts](sql/)

**Dashboard Screenshots**

[View Dashboard Previews](screenshots/)

---

## 9. Analytical Integrity & Limitations

The project distinguishes observed patterns from causal conclusions.

- Recorded sales are not equivalent to profit, contribution margin or audited company-wide revenue.
- Product cost and margin data are unavailable; product profitability cannot be calculated.
- Promotional observations do not provide a suitable unpromoted control group for estimating incremental promotional lift.
- Campaign-window sales cannot be interpreted as incremental campaign-generated revenue or campaign ROI.
- Association-rule metrics describe co-occurrence, not causation.
- Customer cohorts are based on first observed purchases in the available dataset, not necessarily first-ever purchases.
- Observed inactivity does not establish permanent customer churn.
- Dataset week numbers are sequential reporting periods and should not automatically be interpreted as calendar months.

These limitations are maintained to ensure that analytical conclusions remain proportional to the available evidence.

---

## 10. Project Objective

The purpose of this project is to demonstrate an integrated approach to retail business analytics by combining relational database analysis, SQL-based analytical engineering, customer intelligence, commercial performance measurement and executive-level business intelligence.

It demonstrates the process of moving from transaction-level retail data to structured analytical workstreams, identifying commercially relevant patterns, quantifying customer and promotional behaviour, and communicating findings through an integrated business intelligence solution.

**Technology Stack:** PostgreSQL · SQL · DBeaver · Microsoft Power BI · DAX · POWER QUERY

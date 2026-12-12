-- Pg 8
-- Finding how many days does it take a household to make its second purchase after its first observed purchase?
SELECT distinct household_key, day
FROM transaction_data
ORDER by household_key, day;

-- Extracting only the first and second purchase days for each household.
WITH household_purchase_days AS (
SELECT distinct household_key, day
FROM transaction_data
),
ranked_purchase_days AS (
select household_key, day,
ROW_NUMBER() OVER (PARTITION BY household_key
ORDER BY day
) AS purchase_rank
FROM household_purchase_days
)
select household_key,
MAX(day) FILTER (WHERE purchase_rank = 1) AS first_purchase_day,
MAX(day) FILTER (WHERE purchase_rank = 2) AS second_purchase_day
FROM ranked_purchase_days
WHERE purchase_rank <= 2
GROUP BY household_key
ORDER BY household_key;


-- Finding days to second purchase
WITH household_purchase_days AS (
SELECT distinct household_key, day
FROM transaction_data
),
ranked_purchase_days AS (
select household_key, day,
ROW_NUMBER() OVER (PARTITION BY household_key
ORDER BY day
) AS purchase_rank
FROM household_purchase_days
)
select household_key,
MAX(day) FILTER (
WHERE purchase_rank = 1
) AS first_purchase_day,

MAX(day) FILTER (
WHERE purchase_rank = 2
) AS second_purchase_day,

MAX(day) FILTER (
WHERE purchase_rank = 2
) - MAX(day) FILTER (
    WHERE purchase_rank = 1
    ) AS days_to_second_purchase

FROM ranked_purchase_days
WHERE purchase_rank <= 2
GROUP BY household_key
ORDER BY household_key;


-- Aggregating the household-level results into 28-Day Repeat Purchase Rate and Median Days to Second Purchase
WITH household_purchase_days AS (
SELECT distinct household_key, day
FROM transaction_data
),
ranked_purchase_days AS (
select household_key, day,
ROW_NUMBER() OVER (PARTITION BY household_key
ORDER BY day
) AS purchase_rank
FROM household_purchase_days
),
household_first_second as (
select household_key,
MAX(day) FILTER (WHERE purchase_rank = 1) AS first_purchase_day,
MAX(day) FILTER (WHERE purchase_rank = 2) AS second_purchase_day,
MAX(day) FILTER (WHERE purchase_rank = 2) - MAX(day) FILTER (WHERE purchase_rank = 1) AS days_to_second_purchase
FROM ranked_purchase_days
WHERE purchase_rank <= 2
GROUP BY household_key
),
dataset_end AS (
SELECT MAX(day) AS last_day
FROM transaction_data
),
eligible_households AS (
SELECT h.*
FROM household_first_second h
CROSS JOIN dataset_end d
WHERE h.first_purchase_day <= d.last_day - 28
)
SELECT
COUNT(*) AS eligible_households,

COUNT(*) FILTER (
WHERE days_to_second_purchase <= 28
) AS households_repeating_within_28_days,

ROUND(100.0 * COUNT(*) FILTER (
WHERE days_to_second_purchase <= 28
) / NULLIF(COUNT(*), 0), 2
) AS repeat_purchase_rate_28d_pct,

ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_second_purchase) FILTER (
WHERE days_to_second_purchase IS NOT NULL))::numeric, 1) AS median_days_to_second_purchase
FROM eligible_households;


-- Finding first purchase week, subsequent activity weeks, weeks since cohort
WITH household_weeks AS (
SELECT distinct household_key, week_no
FROM transaction_data
),
household_cohorts AS (
select household_key,
MIN(week_no) AS cohort_week
FROM household_weeks
GROUP BY household_key
)
select hw.household_key, hc.cohort_week,
hw.week_no AS activity_week,

hw.week_no - hc.cohort_week
AS weeks_since_cohort

FROM household_weeks hw
JOIN household_cohorts hc
ON hw.household_key = hc.household_key
ORDER by hw.household_key, hw.week_no;


-- Finding what percentage of households from each acquisition cohort continue purchasing in subsequent weeks?
WITH household_weeks AS (
SELECT distinct household_key, week_no
FROM transaction_data
),
household_cohorts AS (
select household_key,
MIN(week_no) AS cohort_week
FROM household_weeks
GROUP BY household_key
),
cohort_sizes AS (
select cohort_week,
COUNT(*) AS cohort_size
FROM household_cohorts
GROUP BY cohort_week
),
cohort_members AS (
select hc.household_key, hc.cohort_week, hw.week_no AS activity_week, 
hw.week_no - hc.cohort_week AS weeks_since_cohort
FROM household_cohorts hc
JOIN household_weeks hw
ON hc.household_key = hw.household_key
),
cohort_activity AS (
select cohort_week,
weeks_since_cohort,
COUNT(DISTINCT household_key) AS active_households
FROM cohort_members
GROUP by cohort_week, weeks_since_cohort
),
cohort_periods AS (
select cs.cohort_week, cs.cohort_size, gs.weeks_since_cohort
FROM cohort_sizes cs
CROSS JOIN LATERAL generate_series(0,(SELECT MAX(week_no) FROM household_weeks) - cs.cohort_week) AS gs(weeks_since_cohort)
)
select cp.cohort_week, cp.weeks_since_cohort, cp.cohort_size,

case WHEN ca.active_households IS NULL THEN 0
ELSE ca.active_households
END AS active_households,

ROUND(100.0 * CASE
WHEN ca.active_households IS NULL THEN 0
ELSE ca.active_households END /
NULLIF(cp.cohort_size, 0), 2) AS retention_pct

FROM cohort_periods cp

LEFT JOIN cohort_activity ca
    ON cp.cohort_week = ca.cohort_week
    AND cp.weeks_since_cohort = ca.weeks_since_cohort

ORDER BY
    cp.cohort_week,
    cp.weeks_since_cohort;


-- Finding Median, 75th, 90th and 95th percentile purchase gaps to establish a defensible inactivity threshold.
WITH household_purchase_days AS (
SELECT distinct household_key, day
FROM transaction_data
),
purchase_intervals AS (
select household_key, day,
LEAD(day) OVER (PARTITION BY household_key
ORDER BY day
) AS next_purchase_day
FROM household_purchase_days
),
purchase_gaps AS (
select household_key,
next_purchase_day - day AS days_between_purchases
FROM purchase_intervals
WHERE next_purchase_day IS NOT NULL
)
SELECT
COUNT(*) AS total_purchase_gaps,
COUNT(DISTINCT household_key) AS households_with_repeat_activity,
ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY days_between_purchases))::numeric, 1) AS median_purchase_gap_days,
ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY days_between_purchases))::numeric, 1) AS p75_purchase_gap_days,
ROUND((PERCENTILE_CONT(0.90)WITHIN GROUP (ORDER BY days_between_purchases))::numeric, 1) AS p90_purchase_gap_days,
ROUND((PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY days_between_purchases))::numeric, 1) AS p95_purchase_gap_days
FROM purchase_gaps;


-- Finding Inactive Households, Inactivity Rate, Reactivated Households, Reactivation Rate
WITH household_purchase_days AS (
SELECT distinct household_key, day
FROM transaction_data
),
purchase_intervals AS (
select household_key, day,

LEAD(day) OVER (PARTITION BY household_key ORDER BY day) AS next_purchase_day
FROM household_purchase_days
),

household_summary AS (
select household_key,
MAX(day) AS last_purchase_day,

BOOL_OR(next_purchase_day - day > 28) AS has_reactivated
FROM purchase_intervals
GROUP BY household_key
),
dataset_end AS (
SELECT MAX(day) AS last_day
FROM transaction_data
),
household_status AS (
select h.household_key,
(d.last_day - h.last_purchase_day > 28) AS inactive_at_end,
h.has_reactivated,
(h.has_reactivated OR d.last_day - h.last_purchase_day > 28) AS observed_inactivity

FROM household_summary h
CROSS JOIN dataset_end d

)
SELECT
COUNT(*) AS total_households,

COUNT(*) FILTER (
WHERE inactive_at_end
) AS inactive_households,

ROUND(100.0 * COUNT(*) FILTER (
WHERE inactive_at_end
) / NULLIF(COUNT(*), 0), 2) AS inactivity_rate_pct,

COUNT(*) FILTER (WHERE has_reactivated) AS reactivated_households,

COUNT(*) FILTER (WHERE observed_inactivity) AS households_with_observed_inactivity,

ROUND(100.0 * COUNT(*) FILTER (WHERE has_reactivated) / NULLIF(COUNT(*) FILTER (WHERE observed_inactivity),0),2) AS reactivation_rate_pct
FROM household_status;























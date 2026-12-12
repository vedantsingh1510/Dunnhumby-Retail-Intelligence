-- Dunnhumby Analytics, Analysis Pg3 (Customer Segmentation & Spending)
select * from hh_demographic;
select * from transaction_data;

-- 1. How much does each household spend, and how frequently does it shop?
select household_key, SUM(sales_value) AS total_spending,
COUNT(DISTINCT basket_id) AS purchase_frequency
FROM transaction_data
GROUP BY household_key
ORDER BY total_spending DESC;

-- How much does each household spend on an average shopping trip (Avg Basket Value)?
select household_key, SUM(sales_value) AS total_spending,
COUNT(DISTINCT basket_id) AS purchase_frequency,
SUM(sales_value) / NULLIF(COUNT(DISTINCT basket_id), 0) AS average_basket_value
FROM transaction_data
GROUP BY household_key
ORDER BY total_spending DESC;

-- How much does each household spend, and how frequently does it shop? && (Avg Basket Value)in one query?
-- (F-Frequency, M-Monetary)
with household_summary as (
select household_key, 
SUM(sales_value) as total_spending, 
COUNT(distinct basket_id) as purchase_frequency
from transaction_data
group by household_key
)
select household_key, total_spending, purchase_frequency,
round(total_spending / nullif(purchase_frequency, 0), 2) as average_basket_value
from household_summary
order by total_spending desc;

-- Calculates the last purchase day and recency for every household. (R-Recency)
WITH dataset_reference AS (
    SELECT
        MAX(day) AS reference_day
    FROM transaction_data
),
household_activity AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day
    FROM transaction_data
    GROUP BY household_key
)
SELECT
    h.household_key,
    h.last_purchase_day,
    d.reference_day,
    d.reference_day - h.last_purchase_day AS recency_days
FROM household_activity h
CROSS JOIN dataset_reference d
ORDER BY recency_days ASC;

-- Combines recency, frequency and monetary value for every household.
with dataset_reference as (
select MAX(day) as reference_day
from transaction_data
),
household_metrics as (
select household_key, MAX(day) as last_purchase_day,
COUNT(distinct basket_id) as purchase_frequency,
SUM(sales_value) as monetary_value
from transaction_data
group by household_key
)
select h.household_key,
d.reference_day - h.last_purchase_day as recency_days,
h.purchase_frequency,
h.monetary_value,
round(h.monetary_value / nullif(h.purchase_frequency, 0), 2) as average_basket_value
from household_metrics h
cross join dataset_reference d
ORDER BY h.monetary_value DESC;

-- Examines the distribution of recency, frequency and monetary value across households.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),
rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
)
SELECT
    COUNT(*) AS total_households,

    MIN(recency_days) AS min_recency,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY recency_days
    ) AS median_recency,
    MAX(recency_days) AS max_recency,

    MIN(purchase_frequency) AS min_frequency,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY purchase_frequency
    ) AS median_frequency,
    MAX(purchase_frequency) AS max_frequency,

    MIN(monetary_value) AS min_monetary,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY monetary_value
    ) AS median_monetary,
    MAX(monetary_value) AS max_monetary

FROM rfm_base;



-- Assigns Recency, Frequency and Monetary scores (1–5) to each household.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),
rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
),
rfm_scores AS (
    SELECT
        household_key,
        recency_days,
        purchase_frequency,
        monetary_value,

        NTILE(5) OVER (
            ORDER BY recency_days DESC, household_key
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY purchase_frequency ASC, household_key
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY monetary_value ASC, household_key
        ) AS m_score

    FROM rfm_base
)
SELECT
    household_key,
    recency_days,
    purchase_frequency,
    monetary_value,
    r_score,
    f_score,
    m_score,
CONCAT(r_score, f_score, m_score) AS rfm_score
FROM rfm_scores
ORDER BY monetary_value DESC;



-- Classifies all 2,500 households into actionable RFM customer segments.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),
rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
),
rfm_scores AS (
    select *,
        NTILE(5) OVER (
            ORDER BY recency_days DESC, household_key
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY purchase_frequency, household_key
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY monetary_value, household_key
        ) AS m_score
        
    FROM rfm_base
)
SELECT
    household_key,
    recency_days,
    purchase_frequency,
    monetary_value,
    r_score,
    f_score,
    m_score,

    CASE
        WHEN r_score >= 4
         AND f_score >= 4
         AND m_score >= 4
            THEN 'Champions'

        WHEN r_score >= 3
         AND f_score >= 4
            THEN 'Loyal Customers'

        WHEN r_score <= 2
         AND (f_score >= 3 OR m_score >= 3)
            THEN 'At-Risk Customers'

        WHEN r_score <= 2
         AND f_score <= 2
         AND m_score <= 2
            THEN 'Hibernating'

        WHEN r_score >= 3
         AND m_score >= 4
         AND f_score <= 3
            THEN 'Big Spenders'

        WHEN r_score >= 4
         AND f_score BETWEEN 2 AND 3
         AND m_score <= 3
            THEN 'Potential Loyalists'

        ELSE 'Regular Customers'
END AS customer_segment
FROM rfm_scores
order by monetary_value desc;


-- Calculates the number and percentage of households in each RFM segment.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),

rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
),
rfm_scores AS (
    SELECT
        *,
        NTILE(5) OVER (
            ORDER BY recency_days DESC, household_key
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY purchase_frequency, household_key
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY monetary_value, household_key
        ) AS m_score
    FROM rfm_base
),
customer_segments AS (
    SELECT
        household_key,
        CASE
            WHEN r_score >= 4
             AND f_score >= 4
             AND m_score >= 4
                THEN 'Champions'

            WHEN r_score >= 3
             AND f_score >= 4
                THEN 'Loyal Customers'

            WHEN r_score <= 2
             AND (f_score >= 3 OR m_score >= 3)
                THEN 'At-Risk Customers'

            WHEN r_score <= 2
             AND f_score <= 2
             AND m_score <= 2
                THEN 'Hibernating'

            WHEN r_score >= 3
             AND m_score >= 4
             AND f_score <= 3
                THEN 'Big Spenders'

            WHEN r_score >= 4
             AND f_score BETWEEN 2 AND 3
             AND m_score <= 3
                THEN 'Potential Loyalists'

            ELSE 'Regular Customers'
        END AS customer_segment
    FROM rfm_scores
)
SELECT
    customer_segment,
    COUNT(*) AS total_households,

    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS household_percentage

FROM customer_segments
GROUP BY customer_segment
ORDER BY total_households DESC;



-- Calculates the number and percentage of households in each RFM segment.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),
rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
),
rfm_scores AS (
    SELECT
        *,
        NTILE(5) OVER (
            ORDER BY recency_days DESC, household_key
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY purchase_frequency, household_key
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY monetary_value, household_key
        ) AS m_score
    FROM rfm_base
),
customer_segments AS (
    SELECT
        household_key,
        CASE
            WHEN r_score >= 4
             AND f_score >= 4
             AND m_score >= 4
                THEN 'Champions'

            WHEN r_score >= 3
             AND f_score >= 4
                THEN 'Loyal Customers'

            WHEN r_score <= 2
             AND (f_score >= 3 OR m_score >= 3)
                THEN 'At-Risk Customers'

            WHEN r_score <= 2
             AND f_score <= 2
             AND m_score <= 2
                THEN 'Hibernating'

            WHEN r_score >= 3
             AND m_score >= 4
             AND f_score <= 3
                THEN 'Big Spenders'

            WHEN r_score >= 4
             AND f_score BETWEEN 2 AND 3
             AND m_score <= 3
                THEN 'Potential Loyalists'

            ELSE 'Regular Customers'
        END AS customer_segment
    FROM rfm_scores
)
SELECT
    customer_segment,
    COUNT(*) AS total_households,

    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS household_percentage

FROM customer_segments
GROUP BY customer_segment
ORDER BY total_households DESC;



-- Calculates sales contribution and spending metrics for each customer segment.
WITH dataset_reference AS (
    SELECT MAX(day) AS reference_day
    FROM transaction_data
),
household_metrics AS (
    SELECT
        household_key,
        MAX(day) AS last_purchase_day,
        COUNT(DISTINCT basket_id) AS purchase_frequency,
        SUM(sales_value) AS monetary_value
    FROM transaction_data
    GROUP BY household_key
),
rfm_base AS (
    SELECT
        h.household_key,
        d.reference_day - h.last_purchase_day AS recency_days,
        h.purchase_frequency,
        h.monetary_value
    FROM household_metrics h
    CROSS JOIN dataset_reference d
),
rfm_scores AS (
    SELECT
        *,
        NTILE(5) OVER (
            ORDER BY recency_days DESC, household_key
        ) AS r_score,

        NTILE(5) OVER (
            ORDER BY purchase_frequency, household_key
        ) AS f_score,

        NTILE(5) OVER (
            ORDER BY monetary_value, household_key
        ) AS m_score
    FROM rfm_base
),
customer_segments AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4
                THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 4
                THEN 'Loyal Customers'
            WHEN r_score <= 2 AND (f_score >= 3 OR m_score >= 3)
                THEN 'At-Risk Customers'
            WHEN r_score <= 2 AND f_score <= 2 AND m_score <= 2
                THEN 'Hibernating'
            WHEN r_score >= 3 AND m_score >= 4 AND f_score <= 3
                THEN 'Big Spenders'
            WHEN r_score >= 4 AND f_score BETWEEN 2 AND 3 AND m_score <= 3
                THEN 'Potential Loyalists'
            ELSE 'Regular Customers'
        END AS customer_segment
    FROM rfm_scores
),
segment_summary AS (
    SELECT
        customer_segment,
        COUNT(*) AS total_households,
        SUM(monetary_value) AS total_sales,
        SUM(purchase_frequency) AS total_baskets,
        AVG(monetary_value) AS avg_spending_per_household
    FROM customer_segments
    GROUP BY customer_segment
)
SELECT
    customer_segment,
    total_households,
    total_sales,

    ROUND(
        100.0 * total_sales / SUM(total_sales) OVER (),
        2
    ) AS sales_contribution_pct,

    ROUND(avg_spending_per_household, 2)
        AS avg_spending_per_household,

    total_baskets,

    ROUND(
        total_sales / NULLIF(total_baskets, 0),
        2
    ) AS average_basket_value
FROM segment_summary
ORDER BY total_sales DESC;



-- Calculates one-time and repeat purchasing households and their percentages.
WITH household_purchases AS (

    SELECT
        household_key,
        COUNT(DISTINCT basket_id) AS total_baskets
    FROM transaction_data
    GROUP BY household_key
),
purchase_segments AS (
    SELECT
        CASE
            WHEN total_baskets = 1
                THEN 'One-Time Purchasers'
            ELSE 'Repeat Purchasers'
        END AS customer_type,

        COUNT(*) AS total_households,
        SUM(total_baskets) AS total_baskets

    FROM household_purchases

    GROUP BY
        CASE
            WHEN total_baskets = 1
                THEN 'One-Time Purchasers'
            ELSE 'Repeat Purchasers'
        END
)

SELECT
    customer_type,
    total_households,

    ROUND(
        100.0 * total_households /
        SUM(total_households) OVER (),
        2
    ) AS customer_percentage,

    total_baskets,

    ROUND(
        total_baskets::numeric /
        NULLIF(total_households, 0),
        2
    ) AS average_baskets_per_household

FROM purchase_segments
ORDER BY total_households DESC;


-- Identifies available homeownership and kid-category classifications.
SELECT
    'Homeownership' AS demographic_type,
    homeowner_desc AS category,
    COUNT(*) AS households
FROM hh_demographic
GROUP BY homeowner_desc

UNION ALL

SELECT
    'Kid Category',
    kid_category_desc,
    COUNT(*)
FROM hh_demographic
GROUP BY kid_category_desc

ORDER BY demographic_type, households DESC;




-- Compares household spending and purchasing behaviour across homeownership categories.
WITH household_spending AS (
    SELECT
        household_key,
        SUM(sales_value) AS total_spending,
        COUNT(DISTINCT basket_id) AS total_baskets
    FROM transaction_data
    GROUP BY household_key
)
SELECT
    d.homeowner_desc,
    COUNT(*) AS total_households,
    SUM(h.total_spending) AS total_sales,
    
    ROUND(AVG(h.total_spending), 2)
        AS avg_spending_per_household,
        
    SUM(h.total_baskets) AS total_baskets,
    ROUND(
        SUM(h.total_spending) /
        NULLIF(SUM(h.total_baskets), 0),
        2
    ) AS average_basket_value,

    ROUND(
        100.0 * SUM(h.total_spending) /
        SUM(SUM(h.total_spending)) OVER (),
        2
    ) AS sales_contribution_pct

FROM hh_demographic d
INNER JOIN household_spending h
    ON d.household_key = h.household_key
GROUP BY d.homeowner_desc
ORDER BY total_sales DESC;



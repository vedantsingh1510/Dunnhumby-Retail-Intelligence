-- Page - 7
-- Market Basket & Cross Selling Analytics

-- Finding most brought product pairs
WITH basket_products AS (
SELECT distinct basket_id, product_id
FROM transaction_data
)
SELECT
a.product_id AS product_a_id,
b.product_id AS product_b_id,
COUNT(*) AS pair_baskets
FROM basket_products a
JOIN basket_products b
ON a.basket_id = b.basket_id
AND a.product_id < b.product_id
GROUP by a.product_id, b.product_id
ORDER by pair_baskets DESC
LIMIT 100;


-- Finding Products, categories and sub-categories of pairs
WITH basket_products AS (
SELECT distinct basket_id, product_id
FROM transaction_data
),
pair_counts AS (
SELECT
a.product_id AS product_a_id,
b.product_id AS product_b_id,
COUNT(*) AS pair_baskets
FROM basket_products a
JOIN basket_products b
ON a.basket_id = b.basket_id
AND a.product_id < b.product_id
GROUP by a.product_id, b.product_id
ORDER BY pair_baskets DESC
LIMIT 100
)
SELECT
pc.product_a_id,
p1.department AS department_a,
p1.commodity_desc AS product_category_a,
p1.sub_commodity_desc AS product_a,

pc.product_b_id,
p2.department AS department_b,
p2.commodity_desc AS product_category_b,
p2.sub_commodity_desc AS product_b,
pc.pair_baskets

FROM pair_counts pc
JOIN product p1
ON pc.product_a_id = p1.product_id
JOIN product p2
ON pc.product_b_id = p2.product_id
ORDER BY pc.pair_baskets DESC;

-- grouping no. of baskets by product id
select product_id, COUNT(DISTINCT basket_id) AS product_baskets
FROM transaction_data
GROUP by product_id
ORDER by product_baskets DESC;


-- Finding support, confidence and lift values
WITH basket_products AS (
SELECT distinct basket_id, product_id
FROM transaction_data
),
total_baskets AS (
SELECT COUNT(DISTINCT basket_id) AS total_baskets
FROM transaction_data
),
product_counts AS (
select product_id,
COUNT(*) AS product_baskets
FROM basket_products
GROUP BY product_id
),
pair_counts AS (
select 
a.product_id AS product_a_id, 
b.product_id AS product_b_id,
COUNT(*) AS pair_baskets
FROM basket_products a
JOIN basket_products b
ON a.basket_id = b.basket_id
AND a.product_id < b.product_id
GROUP by a.product_id, b.product_id
HAVING COUNT(*) >= 100
)
SELECT
pc.product_a_id,
p1.sub_commodity_desc AS product_a,
pc.product_b_id,
p2.sub_commodity_desc AS product_b,
pc.pair_baskets,

ROUND(100.0 * pc.pair_baskets / tb.total_baskets, 4) AS support_pct,

ROUND(100.0 * pc.pair_baskets / pca.product_baskets, 2) AS confidence_a_to_b_pct,

ROUND(100.0 * pc.pair_baskets / pcb.product_baskets, 2) AS confidence_b_to_a_pct,

ROUND(pc.pair_baskets::numeric * tb.total_baskets / (pca.product_baskets::numeric * pcb.product_baskets), 3) AS lift

FROM pair_counts pc
JOIN product_counts pca
    ON pc.product_a_id = pca.product_id
JOIN product_counts pcb
    ON pc.product_b_id = pcb.product_id
CROSS JOIN total_baskets tb
JOIN product p1
    ON pc.product_a_id = p1.product_id
JOIN product p2
    ON pc.product_b_id = p2.product_id
ORDER BY
    lift DESC,
    pair_baskets DESC
LIMIT 100;


-- Finding Cross-Department Purchasing Affinity 
WITH basket_departments AS (
SELECT distinct t.basket_id, p.department
FROM transaction_data t
JOIN product p
ON t.product_id = p.product_id
),
department_pairs AS (
SELECT
a.department AS department_a,
b.department AS department_b,
COUNT(*) AS pair_baskets
FROM basket_departments a
JOIN basket_departments b
ON a.basket_id = b.basket_id
AND a.department < b.department
GROUP by a.department, b.department
)
SELECT
department_a, department_b, pair_baskets
FROM department_pairs
ORDER BY pair_baskets DESC;


-- Finding Department level Support, Confidence, Lift
WITH basket_departments AS (
SELECT distinct t.basket_id, p.department
FROM transaction_data t
JOIN product p
ON t.product_id = p.product_id
WHERE NULLIF(TRIM(p.department), '') IS NOT NULL
),
department_pairs AS (
SELECT
a.department AS department_a,
b.department AS department_b,
COUNT(*) AS pair_baskets
FROM basket_departments a
JOIN basket_departments b
ON a.basket_id = b.basket_id
AND a.department < b.department
GROUP by a.department, b.department
HAVING COUNT(*) >= 500
),
basket_count as (
select count(distinct basket_id) as total_baskets
from transaction_data t
),
department_count AS (
SELECT
department,
COUNT(*) AS basket_departments
FROM basket_departments
GROUP BY department
)
select 
dp.department_a, dp.department_b, dp.pair_baskets,
ROUND(dp.pair_baskets * 100.0 / nullif(bc.total_baskets, 0), 4) as support,
ROUND(dp.pair_baskets * 100.0 / nullif(dca.basket_departments, 0), 3) as confidence_a_to_b,
ROUND(dp.pair_baskets * 100.0 / nullif(dcb.basket_departments, 0), 3) as confidence_b_to_a,
ROUND(dp.pair_baskets::numeric * bc.total_baskets / nullif(dca.basket_departments * dcb.basket_departments, 0), 3) as lift

FROM department_pairs dp
CROSS JOIN basket_count bc
JOIN department_count dca
ON dp.department_a = dca.department
JOIN department_count dcb
ON dp.department_b = dcb.department
ORDER BY lift DESC;


-- finding median values
WITH basket_products AS (
SELECT distinct basket_id, product_id
FROM transaction_data
),
total_baskets AS (
select COUNT(DISTINCT basket_id) AS total_baskets
FROM transaction_data
),
product_counts AS (
select product_id,
COUNT(*) AS product_baskets
FROM basket_products
GROUP BY product_id
),
pair_counts AS (
SELECT
a.product_id AS product_a_id,
b.product_id AS product_b_id,
COUNT(*) AS pair_baskets

FROM basket_products a
JOIN basket_products b
ON a.basket_id = b.basket_id
AND a.product_id < b.product_id
GROUP by a.product_id, b.product_id
HAVING COUNT(*) >= 100
),
scl_metrics AS (
select pc.product_a_id, pc.product_b_id, pc.pair_baskets,
ROUND(100.0 * pc.pair_baskets / tb.total_baskets, 4) AS support_pct,

ROUND(100.0 * pc.pair_baskets / pca.product_baskets, 2) AS confidence_a_to_b_pct,

ROUND(100.0 * pc.pair_baskets / pcb.product_baskets, 2) AS confidence_b_to_a_pct,

ROUND(pc.pair_baskets::numeric * tb.total_baskets / (pca.product_baskets::numeric * pcb.product_baskets), 3) AS lift

FROM pair_counts pc

JOIN product_counts pca
ON pc.product_a_id = pca.product_id

JOIN product_counts pcb
ON pc.product_b_id = pcb.product_id

CROSS JOIN total_baskets tb

ORDER by lift DESC, pair_baskets DESC
LIMIT 100
)
SELECT
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY pair_baskets) AS median_pair_baskets,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY lift) AS median_lift
FROM scl_metrics;


-- categorising 
WITH basket_products AS (
SELECT distinct basket_id, product_id
FROM transaction_data
),
total_baskets AS (
SELECT COUNT(DISTINCT basket_id) AS total_baskets
FROM transaction_data
),
product_counts AS (
SELECT
product_id, COUNT(*) AS product_baskets FROM basket_products
GROUP BY product_id
),
pair_counts AS (
SELECT
a.product_id AS product_a_id,
b.product_id AS product_b_id,
COUNT(*) AS pair_baskets
FROM basket_products a
JOIN basket_products b
ON a.basket_id = b.basket_id
AND a.product_id < b.product_id
GROUP by a.product_id, b.product_id
HAVING COUNT(*) >= 100
),
association_metrics AS (
SELECT
pc.product_a_id,
p1.sub_commodity_desc AS product_a,
pc.product_b_id,
p2.sub_commodity_desc AS product_b,

pca.product_baskets AS product_a_baskets,
pcb.product_baskets AS product_b_baskets,
pc.pair_baskets,

ROUND(100.0 * pc.pair_baskets / tb.total_baskets, 4) AS support_pct,
ROUND(100.0 * pc.pair_baskets / pca.product_baskets, 2) AS confidence_a_to_b_pct,
ROUND(100.0 * pc.pair_baskets / pcb.product_baskets, 2) AS confidence_b_to_a_pct,
ROUND(pc.pair_baskets::numeric * tb.total_baskets / (pca.product_baskets::numeric * pcb.product_baskets), 3) AS lift

FROM pair_counts pc

JOIN product_counts pca
ON pc.product_a_id = pca.product_id

JOIN product_counts pcb
ON pc.product_b_id = pcb.product_id

CROSS JOIN total_baskets tb

JOIN product p1
ON pc.product_a_id = p1.product_id

JOIN product p2
ON pc.product_b_id = p2.product_id
),

top_100 AS (
SELECT *
FROM association_metrics
ORDER BY lift DESC, pair_baskets DESC
LIMIT 100

)
select *,

   CASE
        WHEN pair_baskets > 119.5 AND lift > 302.606
            THEN 'Priority 1 - High Reach, High Lift'

        WHEN pair_baskets <= 119.5 AND lift > 302.606
            THEN 'Priority 2 - Low Reach, High Lift'

        WHEN pair_baskets > 119.5 AND lift <= 302.606
            THEN 'Priority 3 - High Reach, Low Lift'

        ELSE 'Priority 4 - Low Reach, Low Lift'
    END AS opportunity_category

FROM top_100
ORDER BY
    CASE
        WHEN pair_baskets > 119.5 AND lift > 302.606 THEN 1
        WHEN pair_baskets <= 119.5 AND lift > 302.606 THEN 2
        WHEN pair_baskets > 119.5 AND lift <= 302.606 THEN 3
        ELSE 4
    END,
    lift DESC,
    pair_baskets DESC;















































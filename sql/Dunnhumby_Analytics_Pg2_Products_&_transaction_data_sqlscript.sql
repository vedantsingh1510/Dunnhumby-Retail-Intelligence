-- 1. Department performance

SELECT
    COUNT(t.product_id) AS transaction_lines,
    p.department,
    SUM(t.quantity) AS total_quantity_sold,
    SUM(t.sales_value) AS total_sales
FROM transaction_data AS t
INNER JOIN product AS p
    ON t.product_id = p.product_id
GROUP BY p.department
ORDER BY total_sales DESC;


-- 2. Category performance

SELECT
    p.commodity_desc,
    COUNT(*) AS transaction_lines,
    SUM(t.quantity) AS total_quantity_sold,
    SUM(t.sales_value) AS total_sales
FROM transaction_data AS t
INNER JOIN product AS p
    ON t.product_id = p.product_id
GROUP BY p.commodity_desc
ORDER BY total_sales DESC;


-- 3. Subcategory performance

SELECT
    p.sub_commodity_desc,
    COUNT(*) AS transaction_lines,
    SUM(t.sales_value) AS total_sales,
    SUM(t.quantity) AS total_quantity_sold
FROM transaction_data AS t
INNER JOIN product AS p
    ON t.product_id = p.product_id
GROUP BY p.sub_commodity_desc
ORDER BY total_sales DESC;


-- 4. National vs Private brand analysis

SELECT
    p.brand,
    COUNT(*) AS transaction_lines,
    SUM(t.sales_value) AS total_sales,
    SUM(t.quantity) AS total_quantity_sold
FROM transaction_data AS t
INNER JOIN product AS p
    ON t.product_id = p.product_id
GROUP BY p.brand
ORDER BY total_sales DESC;


-- 5. Top-performing products

SELECT
    t.product_id,
    p.department,
    p.commodity_desc,
    COUNT(*) AS transaction_lines,
    SUM(t.sales_value) AS total_sales
FROM transaction_data AS t
INNER JOIN product AS p
    ON t.product_id = p.product_id
GROUP BY
    t.product_id,
    p.department,
    p.commodity_desc
ORDER BY total_sales DESC
LIMIT 10;


-- 6. Overall weekly sales trend

SELECT
    week_no,
    COUNT(*) AS transaction_lines,
    SUM(sales_value) AS weekly_sales,
    SUM(quantity) AS total_quantity_sold
FROM transaction_data
GROUP BY week_no
ORDER BY week_no;


-- 7. Week-over-Week analysis

WITH weekly_sales AS (
    SELECT
        week_no,
        COUNT(*) AS transaction_lines,
        SUM(sales_value) AS weekly_sales
    FROM transaction_data
    GROUP BY week_no
),

weekly_comparison AS (
    SELECT
        week_no,
        transaction_lines,
        weekly_sales,
        LAG(weekly_sales) OVER (
            ORDER BY week_no
        ) AS previous_week_sales
    FROM weekly_sales
)

SELECT
    week_no,
    transaction_lines,
    weekly_sales,
    previous_week_sales,
    weekly_sales - previous_week_sales AS sales_change,
    ROUND(
        (
            100.0 * (weekly_sales - previous_week_sales)
            / NULLIF(previous_week_sales, 0)
        )::numeric,
        2
    ) AS wow_growth_percentage
FROM weekly_comparison
ORDER BY week_no;


-- 8. Store-level performance

SELECT
    store_id,
    COUNT(*) AS transaction_lines,
    COUNT(DISTINCT basket_id) AS total_baskets,
    COUNT(DISTINCT household_key) AS total_households,
    SUM(sales_value) AS total_sales,
    SUM(sales_value) /
        NULLIF(COUNT(DISTINCT basket_id), 0) AS avg_basket_value
FROM transaction_data
GROUP BY store_id
ORDER BY total_sales DESC;
-- Dimension 1
-- Finding products, and stores per promotion type
WITH promotion_summary AS (
    SELECT
        promotion_type,
        COUNT(*) AS total_records,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT store_id) AS unique_stores
    FROM vw_causal_data_labeled
    GROUP BY promotion_type
)
SELECT
    promotion_type,
    total_records,
    unique_products,
    unique_stores,
    ROUND(total_records * 100.0 / NULLIF(SUM(total_records) OVER (), 0), 2) AS promotional_share_percentage
FROM promotion_summary
ORDER BY total_records DESC;


-- grouping products by which position they were displayed
WITH display_summary AS (
    SELECT
        display_location,
        COUNT(*) AS total_display_records,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT store_id) AS unique_stores
    FROM vw_causal_data_labeled
    WHERE display_location <> 'No Display'
    GROUP BY display_location
)
SELECT
    display_location,
    total_display_records,
    unique_products,
    unique_stores,
    ROUND(
        total_display_records * 100.0 /
        NULLIF(SUM(total_display_records) OVER (), 0),
        2
    ) AS display_placement_share_pct
FROM display_summary
ORDER BY total_display_records DESC;


-- grouping products & stores by mailer placement
WITH mailer_summary AS (
    SELECT
        mailer_placement,
        COUNT(*) AS total_mailer_records,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT store_id) AS unique_stores
    FROM vw_causal_data_labeled
    WHERE mailer_placement NOT IN (
        'No Mailer',
        'Unknown / Missing'
    )
    GROUP BY mailer_placement
)
SELECT
    mailer_placement,
    total_mailer_records,
    unique_products,
    unique_stores,
    ROUND(
        total_mailer_records * 100.0 /
        NULLIF(SUM(total_mailer_records) OVER (), 0),
        2
    ) AS mailer_placement_share_pct
FROM mailer_summary
ORDER BY total_mailer_records DESC;


-- finding
WITH transaction_summary AS (
    SELECT
        product_id,
        store_id,
        week_no,

        SUM(sales_value) AS total_sales,
        SUM(quantity) AS total_units,
        COUNT(*) AS transaction_lines

    FROM transaction_data
    GROUP BY
        product_id,
        store_id,
        week_no
),
promotion_performance AS (
    SELECT
        c.promotion_type,

        COUNT(*) AS product_store_week_records,

        COUNT(t.product_id) AS records_with_sales,

        SUM(t.total_sales) AS total_sales,

        SUM(t.total_units) AS total_units_sold,

        SUM(t.transaction_lines) AS total_transaction_lines

    FROM vw_causal_data_labeled c

    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no

    GROUP BY c.promotion_type
)

SELECT
    promotion_type,
    product_store_week_records,
    records_with_sales,

    CASE
        WHEN total_sales IS NULL THEN 0
        ELSE ROUND(total_sales, 2)
    END AS total_sales,

    CASE
        WHEN total_units_sold IS NULL THEN 0
        ELSE total_units_sold
    END AS total_units_sold,

    ROUND(
        CASE
            WHEN total_sales IS NULL THEN 0
            ELSE total_sales
        END / NULLIF(product_store_week_records, 0),
        2
    ) AS avg_sales_per_product_store_week,

    total_transaction_lines

FROM promotion_performance

ORDER BY total_sales DESC NULLS LAST;



-- Placement-Level Commercial Performance
WITH transaction_summary AS (
    SELECT
        product_id,
        store_id,
        week_no,

        SUM(sales_value) AS total_sales,
        SUM(quantity) AS total_units_sold,
        COUNT(*) AS transaction_lines

    FROM transaction_data

    GROUP BY
        product_id,
        store_id,
        week_no
),

placement_performance AS (

    -- In-store display placement performance
    SELECT
        'Display' AS placement_dimension,
        c.display_location AS placement,

        COUNT(*) AS total_records,

        COUNT(t.product_id) AS records_with_transactions,

        SUM(t.total_sales) AS total_sales,

        SUM(t.total_units_sold) AS total_units_sold,

        SUM(t.transaction_lines) AS total_transaction_lines

    FROM vw_causal_data_labeled c

    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no

    WHERE c.display_location <> 'No Display'
      AND c.display_location <> 'Unknown / Missing'

    GROUP BY c.display_location

    UNION ALL

    
    -- Mailer placement performance
    WITH transaction_summary AS (
    SELECT
        product_id,
        store_id,
        week_no,

        SUM(sales_value) AS total_sales,
        SUM(quantity) AS total_units_sold,
        COUNT(*) AS transaction_lines

    FROM transaction_data

    GROUP BY
        product_id,
        store_id,
        week_no
),

placement_performance AS (

    -- In-store display placement performance
    SELECT
        'Display' AS placement_dimension,
        c.display_location AS placement,

        COUNT(*) AS total_records,

        COUNT(t.product_id) AS records_with_transactions,

        SUM(t.total_sales) AS total_sales,

        SUM(t.total_units_sold) AS total_units_sold,

        SUM(t.transaction_lines) AS total_transaction_lines

    FROM vw_causal_data_labeled c

    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no

    WHERE c.display_location <> 'No Display'
      AND c.display_location <> 'Unknown / Missing'

    GROUP BY c.display_location

    UNION ALL

    -- Mailer placement performance
 WITH transaction_summary AS (
    SELECT
        product_id,
        store_id,
        week_no,
        SUM(sales_value) AS total_sales,
        SUM(quantity) AS total_units_sold,
        COUNT(*) AS transaction_lines
    FROM transaction_data
    GROUP BY product_id, store_id, week_no
),

display_performance AS (
    SELECT
        'Display'::TEXT AS placement_dimension,
        c.display_location::TEXT AS placement,
        COUNT(*) AS total_records,
        COUNT(t.product_id) AS records_with_transactions,
        SUM(t.total_sales) AS total_sales,
        SUM(t.total_units_sold) AS total_units_sold,
        SUM(t.transaction_lines) AS total_transaction_lines
    FROM vw_causal_data_labeled c
    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no
    WHERE c.display_location NOT IN (
        'No Display', 'Unknown / Missing'
    )
    GROUP BY c.display_location
),

mailer_performance AS (
    SELECT
        'Mailer'::TEXT AS placement_dimension,
        c.mailer_placement::TEXT AS placement,
        COUNT(*) AS total_records,
        COUNT(t.product_id) AS records_with_transactions,
        SUM(t.total_sales) AS total_sales,
        SUM(t.total_units_sold) AS total_units_sold,
        SUM(t.transaction_lines) AS total_transaction_lines
    FROM vw_causal_data_labeled c
    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no
    WHERE c.mailer_placement NOT IN (
        'No Mailer', 'Unknown / Missing'
    )
    GROUP BY c.mailer_placement
),

combined_performance AS (
    SELECT * FROM display_performance

    UNION ALL

    SELECT * FROM mailer_performance
)

SELECT
    placement_dimension,
    placement,
    total_records,
    records_with_transactions,

    CASE
        WHEN total_sales IS NULL THEN 0
        ELSE ROUND(total_sales, 2)
    END AS total_sales,

    CASE
        WHEN total_units_sold IS NULL THEN 0
        ELSE total_units_sold
    END AS total_units_sold,

    ROUND(
        total_sales / NULLIF(total_records, 0), 2
    ) AS avg_sales_per_product_store_week,

    ROUND(
        total_sales / NULLIF(records_with_transactions, 0), 2
    ) AS sales_per_record_with_transactions,

    total_transaction_lines

FROM combined_performance

ORDER BY placement_dimension, total_sales DESC NULLS LAST;


-- Placement-Level Commercial Performance is complete
WITH transaction_summary AS (
    SELECT
        product_id,
        store_id,
        week_no,
        SUM(sales_value) AS total_sales,
        SUM(quantity) AS total_units_sold,
        COUNT(*) AS transaction_lines
    FROM transaction_data
    GROUP BY product_id, store_id, week_no
),

display_performance AS (
    SELECT
        'Display'::TEXT AS placement_dimension,
        c.display_location::TEXT AS placement,
        COUNT(*) AS total_records,
        COUNT(t.product_id) AS records_with_transactions,
        SUM(t.total_sales) AS total_sales,
        SUM(t.total_units_sold) AS total_units_sold,
        SUM(t.transaction_lines) AS total_transaction_lines
    FROM vw_causal_data_labeled c
    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no
    WHERE c.display_location NOT IN (
        'No Display', 'Unknown / Missing'
    )
    GROUP BY c.display_location
),

mailer_performance AS (
    SELECT
        'Mailer'::TEXT AS placement_dimension,
        c.mailer_placement::TEXT AS placement,
        COUNT(*) AS total_records,
        COUNT(t.product_id) AS records_with_transactions,
        SUM(t.total_sales) AS total_sales,
        SUM(t.total_units_sold) AS total_units_sold,
        SUM(t.transaction_lines) AS total_transaction_lines
    FROM vw_causal_data_labeled c
    LEFT JOIN transaction_summary t
        ON c.product_id = t.product_id
        AND c.store_id = t.store_id
        AND c.week_no = t.week_no
    WHERE c.mailer_placement NOT IN (
        'No Mailer', 'Unknown / Missing'
    )
    GROUP BY c.mailer_placement
),

combined_performance AS (
    SELECT * FROM display_performance

    UNION ALL

    SELECT * FROM mailer_performance
)

SELECT
    placement_dimension,
    placement,
    total_records,
    records_with_transactions,

    CASE
        WHEN total_sales IS NULL THEN 0
        ELSE ROUND(total_sales, 2)
    END AS total_sales,

    CASE
        WHEN total_units_sold IS NULL THEN 0
        ELSE total_units_sold
    END AS total_units_sold,

    ROUND(
        total_sales / NULLIF(total_records, 0), 2
    ) AS avg_sales_per_product_store_week,

    ROUND(
        total_sales / NULLIF(records_with_transactions, 0), 2
    ) AS sales_per_record_with_transactions,

    total_transaction_lines

FROM combined_performance

ORDER BY placement_dimension, total_sales DESC NULLS LAST;








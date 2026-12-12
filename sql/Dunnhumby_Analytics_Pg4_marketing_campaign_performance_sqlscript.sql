-- campaign_desc
select * from campaign_desc;

-- Finding info on campaigns
select description, campaign, start_day, end_day, end_day-start_day as total_campaign_days
from campaign_desc;

-- Finding types of campaign, total campaigns & avg duration of campaigns
with campaign_description as (
select description, campaign, start_day, end_day, end_day-start_day+1 as total_campaign_days
from campaign_desc
)
select count(distinct description) as types_of_campaign, count(distinct campaign) as total_campaigns, 
AVG(total_campaign_days) as avg_campaign_days_duration
from campaign_description;

-- finding No of campaigns, avg duration by campaign types
SELECT
    description,
    COUNT(campaign) AS total_campaigns,
    ROUND(AVG(end_day - start_day + 1), 0) AS avg_duration_days
FROM campaign_desc
GROUP BY description
ORDER BY description;


-- campaign_table
select * from campaign_table;

-- finding which type campaign taregted the most households
select count(household_key) as total_households, description
from campaign_table
group by description
order by total_households desc;

-- finding which campaign taregted the most households
select count(household_key) as total_households, campaign
from campaign_table
group by campaign
order by total_households desc;

-- finding how many campaigns were assigned to target each household
select household_key, count(distinct campaign) as total_campaigns
from campaign_table
group by household_key;

-- finding distribution of households by campaign assignments.
with household_description as (
select household_key, count(distinct campaign) as total_campaigns
from campaign_table
group by household_key
)
SELECT
    total_campaigns,
    COUNT(*) AS number_of_households
FROM household_description
GROUP BY total_campaigns
ORDER BY total_campaigns;


-- Finding Campaign level transaction and sales metrics
with campaign_households as (
select c.campaign, count(distinct c.household_key) as total_targeted_households
from campaign_table as c
group by c.campaign
),
campaign_sales as (
select c.campaign, ch.total_targeted_households, 
count(distinct t.household_key) as total_purchasing_household, 
ROUND(COUNT(DISTINCT t.household_key) * 100.0 / NULLIF(ch.total_targeted_households, 0), 2) AS participating_rate,
sum(t.sales_value) as total_sales, count(distinct t.basket_id) as total_baskets,
ROUND(SUM(t.sales_value) / NULLIF(COUNT(DISTINCT t.basket_id), 0), 2) AS avg_basket_value
from campaign_table as c
inner join campaign_households ch
on c.campaign = ch.campaign 

inner join transaction_data t
on c.household_key = t.household_key

inner join campaign_desc cd
on c.campaign = cd.campaign

where t.day between cd.start_day and cd.end_day
GROUP by c.campaign, ch.total_targeted_households
)
select * from campaign_sales;


-- Finding campaign level sales and transaction data pt2 (3 additional metrics)
with campaign_households as (
select c.campaign, count(distinct c.household_key) as total_targeted_households
from campaign_table as c
group by c.campaign
),
campaign_sales as (
select c.campaign, ch.total_targeted_households, 
count(distinct t.household_key) as total_purchasing_household, 
ROUND(COUNT(DISTINCT t.household_key) * 100.0 / NULLIF(ch.total_targeted_households, 0), 2) AS participating_rate,
sum(t.sales_value) as total_sales, count(distinct t.basket_id) as total_baskets,
ROUND(SUM(t.sales_value) / NULLIF(COUNT(DISTINCT t.basket_id), 0), 2) AS avg_basket_value,
ROUND(SUM(t.sales_value) / nullif(count(distinct c.household_key),0), 2) as sales_per_target_household,
ROUND(SUM(t.sales_value) / nullif(count(distinct t.household_key),0), 2) as sales_per_purchasing_household,
ROUND(count(distinct t.basket_id) / nullif(count(distinct t.household_key),0), 2) as baskets_per_purchasing_household
from campaign_table as c
inner join campaign_households ch
on c.campaign = ch.campaign 

inner join transaction_data t
on c.household_key = t.household_key

inner join campaign_desc cd
on c.campaign = cd.campaign

where t.day between cd.start_day and cd.end_day
GROUP by c.campaign, ch.total_targeted_households
)
select * from campaign_sales;



-- Finding Campaign type (Type A,B,C) sales metrics
WITH campaign_performance AS (
    SELECT
        c.campaign,
        COUNT(DISTINCT c.household_key) AS targeted_households,
        COUNT(DISTINCT t.household_key) AS purchasing_households,
        SUM(t.sales_value) AS total_sales,
        COUNT(DISTINCT t.basket_id) AS total_baskets
    FROM campaign_table c
    INNER JOIN campaign_desc cd
        ON c.campaign = cd.campaign
    LEFT JOIN transaction_data t
        ON c.household_key = t.household_key
        AND t.day BETWEEN cd.start_day AND cd.end_day
    GROUP BY c.campaign
),
campaign_type_metrics AS (
    SELECT
        cd.description AS campaign_type,
        cp.campaign,
        cd.end_day - cd.start_day + 1 AS campaign_duration,
        cp.total_sales,
        cp.total_baskets,
        cp.purchasing_households
    FROM campaign_performance cp
    INNER JOIN campaign_desc cd
        ON cp.campaign = cd.campaign
)
SELECT
    campaign_type,
    COUNT(DISTINCT campaign) AS total_campaigns,
    SUM(total_sales) AS total_campaign_period_sales,
    ROUND(SUM(total_sales) / COUNT(DISTINCT campaign), 2) AS avg_sales_per_campaign,
    ROUND(SUM(total_sales) / NULLIF(SUM(campaign_duration), 0), 2) AS sales_per_campaign_day,
    ROUND(SUM(total_sales) / NULLIF(SUM(total_baskets), 0), 2) AS avg_basket_value,
    ROUND(SUM(total_baskets)::numeric / NULLIF(SUM(purchasing_households), 0), 2) AS baskets_per_purchasing_household
FROM campaign_type_metrics
GROUP BY campaign_type
ORDER BY campaign_type;


--
CREATE INDEX IF NOT EXISTS idx_transaction_household_day
ON transaction_data (household_key, day);

-- finding How many campaigns assigned to a household were associated with purchasing activity during their active periods?
WITH household_campaign_engagement AS (
    select ct.household_key, ct.campaign,
        CASE
            WHEN EXISTS (
                SELECT 1
                FROM transaction_data td
                WHERE td.household_key = ct.household_key
                  AND td.day BETWEEN cd.start_day AND cd.end_day
            )
            THEN 1
            ELSE 0
        END AS made_purchase
    FROM campaign_table ct
    INNER JOIN campaign_desc cd
        ON ct.campaign = cd.campaign
)
SELECT
    household_key,
    
    COUNT(DISTINCT campaign)
        AS total_assigned_campaigns,

    COUNT(DISTINCT CASE
        WHEN made_purchase = 1 THEN campaign
    END) AS campaigns_with_purchases,

    ROUND(COUNT(DISTINCT case 
	    WHEN made_purchase = 1 THEN campaign
        END)::NUMERIC * 100 / NULLIF(COUNT(DISTINCT campaign), 0), 2) AS campaign_participation_rate

FROM household_campaign_engagement
GROUP BY household_key
ORDER BY campaign_participation_rate ASC;


-- Which customer segments received the most campaign assignments? What share of targeted households belongs to each segment?
WITH segment_targeting AS (
    SELECT
        r.customer_segment,
        COUNT(DISTINCT ct.household_key) AS targeted_households,
        COUNT(*) AS campaign_assignments
        
    FROM campaign_table ct
    INNER JOIN vw_household_rfm_profile r
    ON ct.household_key = r.household_key
    GROUP BY r.customer_segment
)
SELECT
    customer_segment,
    targeted_households,
    campaign_assignments,
    
    ROUND(
        campaign_assignments::NUMERIC /
        NULLIF(targeted_households, 0), 2
    ) AS avg_campaigns_per_household,

    ROUND(
        targeted_households * 100.0 /
        NULLIF(SUM(targeted_households) OVER (), 0), 2
    ) AS targeting_share_pct
    
FROM segment_targeting
ORDER BY targeted_households DESC;


-- Which customer segments demonstrate the highest purchasing participation during the campaigns to which they were assigned?
WITH segment_targeting AS (
    SELECT
        r.customer_segment,

        COUNT(DISTINCT ct.household_key) AS targeted_households,

        COUNT(DISTINCT t.household_key) AS purchasing_households,

        COUNT(DISTINCT (ct.campaign, ct.household_key))
            AS total_campaign_assignments,

        COUNT(DISTINCT (ct.campaign, t.household_key))
FILTER (WHERE t.household_key IS NOT NULL) as total_purchasing_campaign_assignments

    FROM campaign_table ct
    INNER JOIN campaign_desc cd
        ON ct.campaign = cd.campaign
    INNER JOIN vw_household_rfm_profile r
        ON ct.household_key = r.household_key
    LEFT JOIN transaction_data t
        ON ct.household_key = t.household_key
        AND t.day BETWEEN cd.start_day AND cd.end_day
    GROUP BY r.customer_segment
)
SELECT
    customer_segment,
    targeted_households,
    purchasing_households,
    total_campaign_assignments,
    total_purchasing_campaign_assignments,
    
    ROUND(total_purchasing_campaign_assignments * 100.0 / NULLIF(total_campaign_assignments, 0), 2) AS campaign_participation_rate
FROM segment_targeting
ORDER BY campaign_participation_rate DESC;


-- Which RFM customer segments generate higher spending and purchase frequency during the active periods of campaigns assigned to them?
with segment_metrics as (
select r.customer_segment,
SUM(t.sales_value) as total_sales,
count(distinct t.household_key) as total_purchasing_households,
count(distinct t.basket_id) as total_baskets
FROM campaign_table ct
    INNER JOIN campaign_desc cd
        ON ct.campaign = cd.campaign
    INNER JOIN vw_household_rfm_profile r
        ON ct.household_key = r.household_key
    INNER JOIN transaction_data t
        ON ct.household_key = t.household_key
        AND t.day BETWEEN cd.start_day AND cd.end_day
    GROUP BY r.customer_segment
)
select customer_segment, total_sales, total_purchasing_households, total_baskets, 
round(total_sales / nullif(total_purchasing_households, 0), 2) as avg_sales_per_purchasing_household,
round(total_baskets:: numeric / nullif(total_purchasing_households, 0), 2) as avg_baskets_per_purchasing_household,
ROUND(total_baskets::numeric / NULLIF(total_purchasing_households, 0), 2) AS avg_baskets_per_purchasing_household
from segment_metrics
order by total_sales desc;


-- How does each of the 30 campaigns perform across reach, participation and commercial outcomes?
WITH campaign_households AS (
    SELECT
        campaign,
        COUNT(DISTINCT household_key) AS total_targeted_households
    FROM campaign_table
    GROUP BY campaign
),
campaign_sales AS (
    SELECT
        cd.campaign,
        cd.description AS campaign_type,
        cd.end_day - cd.start_day + 1 AS campaign_duration_days,

        COALESCE(ch.total_targeted_households, 0)
            AS total_targeted_households,

        COUNT(DISTINCT t.household_key)
            AS total_purchasing_households,

        ROUND(
            COUNT(DISTINCT t.household_key) * 100.0 /
            NULLIF(ch.total_targeted_households, 0), 2
        ) AS participating_rate,

        COALESCE(SUM(t.sales_value), 0) AS total_sales,

        COUNT(DISTINCT t.basket_id) AS total_baskets,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(ch.total_targeted_households, 0), 2
        ) AS sales_per_target_household,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(COUNT(DISTINCT t.household_key), 0), 2
        ) AS sales_per_purchasing_household,

        ROUND(
            COUNT(DISTINCT t.basket_id)::NUMERIC /
            NULLIF(COUNT(DISTINCT t.household_key), 0), 2
        ) AS baskets_per_purchasing_household,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(cd.end_day - cd.start_day + 1, 0), 2
        ) AS sales_per_campaign_day

    FROM campaign_desc cd

    LEFT JOIN campaign_households ch
        ON cd.campaign = ch.campaign

    LEFT JOIN campaign_table c
        ON cd.campaign = c.campaign

    LEFT JOIN transaction_data t
        ON c.household_key = t.household_key
        AND t.day BETWEEN cd.start_day AND cd.end_day

    GROUP BY
        cd.campaign,
        cd.description,
        cd.start_day,
        cd.end_day,
        ch.total_targeted_households
)

SELECT *
FROM campaign_sales
ORDER BY total_sales DESC;


-- Ranking the campaigns
WITH campaign_households AS (
    SELECT
        campaign,
        COUNT(DISTINCT household_key) AS total_targeted_households
    FROM campaign_table
    GROUP BY campaign
),
campaign_sales AS (
    SELECT
        cd.campaign,
        cd.description AS campaign_type,
        cd.end_day - cd.start_day + 1 AS campaign_duration_days,

        COALESCE(ch.total_targeted_households, 0)
            AS total_targeted_households,

        COUNT(DISTINCT t.household_key)
            AS total_purchasing_households,

        ROUND(
            COUNT(DISTINCT t.household_key) * 100.0 /
            NULLIF(ch.total_targeted_households, 0), 2
        ) AS participating_rate,

        COALESCE(SUM(t.sales_value), 0) AS total_sales,

        COUNT(DISTINCT t.basket_id) AS total_baskets,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(ch.total_targeted_households, 0), 2
        ) AS sales_per_target_household,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(COUNT(DISTINCT t.household_key), 0), 2
        ) AS sales_per_purchasing_household,

        ROUND(
            COUNT(DISTINCT t.basket_id)::NUMERIC /
            NULLIF(COUNT(DISTINCT t.household_key), 0), 2
        ) AS baskets_per_purchasing_household,

        ROUND(
            COALESCE(SUM(t.sales_value), 0) /
            NULLIF(cd.end_day - cd.start_day + 1, 0), 2
        ) AS sales_per_campaign_day

    FROM campaign_desc cd

    LEFT JOIN campaign_households ch
        ON cd.campaign = ch.campaign

    LEFT JOIN campaign_table c
        ON cd.campaign = c.campaign

    LEFT JOIN transaction_data t
        ON c.household_key = t.household_key
        AND t.day BETWEEN cd.start_day AND cd.end_day

    GROUP BY
        cd.campaign,
        cd.description,
        cd.start_day,
        cd.end_day,
        ch.total_targeted_households
)

SELECT
    campaign,
    campaign_type,
    campaign_duration_days,
    total_targeted_households,
    total_purchasing_households,
    participating_rate,
    total_sales,
    sales_per_campaign_day,
    sales_per_purchasing_household,

    -- Rank by purchase participation
    DENSE_RANK() OVER (
        ORDER BY participating_rate DESC NULLS LAST
    ) AS participation_rank,

    -- Rank by duration-adjusted sales
    DENSE_RANK() OVER (
        ORDER BY sales_per_campaign_day DESC NULLS LAST
    ) AS sales_per_day_rank,

    -- Rank by spending intensity
    DENSE_RANK() OVER (
        ORDER BY sales_per_purchasing_household DESC NULLS LAST
    ) AS spending_intensity_rank,

    -- Rank by campaign reach
    DENSE_RANK() OVER (
        ORDER BY total_targeted_households DESC
    ) AS reach_rank

FROM campaign_sales
ORDER BY sales_per_day_rank, campaign;





































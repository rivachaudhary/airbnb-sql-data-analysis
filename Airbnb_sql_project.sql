-- =====================================================
-- AIRBNB-STYLE BOOKING DATA ANALYSIS USING SQL
-- =====================================================
--
-- Dataset tables used:
-- 1. fact_bookings  -> main booking transactions
-- 2. dim_customer   -> customer details
-- 3. dim_host       -> host details
-- 4. dim_property   -> property details
-- 5. dim_date       -> date details
--
-- Project aim:
-- To analyze bookings, revenue, customer behavior,
-- host performance, property performance, and time trends
-- using a star schema data warehouse structure.
--
-- SQL concepts used:
-- JOIN (INNER JOIN, LEFT JOIN), GROUP BY, HAVING,
-- Subqueries, CTEs (WITH clause), Window Functions
-- (RANK, LAG, SUM OVER), CASE WHEN, Aggregate Functions
--
-- Important:
-- Run one query at a time.
-- After running one query, check the output,
-- then move to the next section.
-- Compatible with MySQL 8.0+ and PostgreSQL 13+
-- =====================================================


-- =====================================================
-- SECTION 1: DATABASE SCHEMA (TABLE STRUCTURE)
-- =====================================================
--
-- This section defines all five tables used in the project.
-- The schema follows a star schema design:
-- fact_bookings is the central fact table,
-- and the four dim_ tables are dimension tables connected to it.
-- =====================================================

CREATE TABLE dim_customer (
    customer_id      INT PRIMARY KEY,
    first_name       VARCHAR(100),
    last_name        VARCHAR(100),
    age_group        VARCHAR(20),
    gender           VARCHAR(20),
    nationality      VARCHAR(100),
    customer_segment VARCHAR(50)
);

CREATE TABLE dim_host (
    host_id          INT PRIMARY KEY,
    host_name        VARCHAR(150),
    superhost_flag   BOOLEAN,
    total_listings   INT,
    host_since_year  INT,
    response_time    VARCHAR(100)
);

CREATE TABLE dim_property (
    property_id      INT PRIMARY KEY,
    host_id          INT,
    property_type    VARCHAR(50),
    room_type        VARCHAR(50),
    location_city    VARCHAR(100),
    location_country VARCHAR(100),
    no_of_bedrooms   INT,
    no_of_bathrooms  INT,
    amenities        TEXT,
    price_per_night  DECIMAL(10,2)
);

CREATE TABLE dim_date (
    date_id      INT PRIMARY KEY,
    full_date    DATE,
    day          INT,
    month        INT,
    quarter      INT,
    year         INT,
    weekday_name VARCHAR(20),
    is_weekend   BOOLEAN
);

CREATE TABLE fact_bookings (
    booking_id       INT PRIMARY KEY,
    property_id      INT,
    date_id          INT,
    customer_id      INT,
    host_id          INT,
    revenue          DECIMAL(10,2),
    nights_booked    INT,
    number_of_guests INT,
    cleaning_fee     DECIMAL(10,2),
    service_fee      DECIMAL(10,2)
);


-- =====================================================
-- SECTION 2: DATA CHECKS AND CLEANING
-- =====================================================
--
-- Before analysis, we validate that the data is clean.
-- This section checks for missing values, duplicates,
-- invalid entries, and data consistency issues.
-- =====================================================


-- Query 1: Row count check for all tables
-- Purpose:
-- Confirms that all five tables have been loaded correctly.
-- This has to be run first to verify the data is all there.
-- This query checks how many rows are present in each table. I used this to confirm that the data has been loaded properly into all tables before starting analysis.

SELECT COUNT(*) AS total_customers  FROM dim_customer;
SELECT COUNT(*) AS total_hosts      FROM dim_host;
SELECT COUNT(*) AS total_properties FROM dim_property;
SELECT COUNT(*) AS total_dates      FROM dim_date;
SELECT COUNT(*) AS total_bookings   FROM fact_bookings;


-- Query 2: Preview joined data
-- Purpose:
-- Shows a sample of 5 rows joining fact_bookings with dim_property.
-- Useful for confirming the join key (property_id) works correctly.
-- This query checks whether the join between fact_bookings and dim_property is working correctly using property_id. I limited it to 5 rows just to preview the data.

SELECT *
FROM fact_bookings fb
JOIN dim_property dp ON fb.property_id = dp.property_id
LIMIT 5;


-- Query 3: Check for NULL values in fact_bookings
-- Purpose:
-- NULL values in a fact table silently corrupt aggregations.
-- For example, SUM ignores NULLs, which can undercount revenue.
-- This query counts how many nulls exist in each important column.

SELECT
    SUM(CASE WHEN booking_id       IS NULL THEN 1 ELSE 0 END) AS null_booking_id,
    SUM(CASE WHEN property_id      IS NULL THEN 1 ELSE 0 END) AS null_property_id,
    SUM(CASE WHEN date_id          IS NULL THEN 1 ELSE 0 END) AS null_date_id,
    SUM(CASE WHEN customer_id      IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN host_id          IS NULL THEN 1 ELSE 0 END) AS null_host_id,
    SUM(CASE WHEN revenue          IS NULL THEN 1 ELSE 0 END) AS null_revenue,
    SUM(CASE WHEN nights_booked    IS NULL THEN 1 ELSE 0 END) AS null_nights_booked,
    SUM(CASE WHEN number_of_guests IS NULL THEN 1 ELSE 0 END) AS null_number_of_guests
FROM fact_bookings;


-- Query 4: Check for duplicate booking IDs
-- Purpose:
-- booking_id is the primary key and must be unique.
-- Duplicate IDs would mean the same booking was recorded twice,
-- which inflates all revenue and booking count figures.

SELECT
    booking_id,
    COUNT(*) AS duplicate_count
FROM fact_bookings
GROUP BY booking_id
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;


-- Query 5: Check for invalid values
-- Purpose:
-- Revenue, nights booked, and number of guests cannot be
-- zero or negative. This query flags any such records.

SELECT
    booking_id,
    revenue,
    nights_booked,
    number_of_guests
FROM fact_bookings
WHERE revenue          <= 0
   OR nights_booked    <= 0
   OR number_of_guests <= 0;


-- Query 6: Check distinct values in customer segment
-- Purpose:
-- Confirms that customer_segment only contains expected values
-- like Budget, Standard, Premium, with no typos or extra spaces.

SELECT DISTINCT customer_segment
FROM dim_customer
ORDER BY customer_segment;


-- Query 7: Check for orphaned foreign keys using LEFT JOIN
-- Purpose:
-- Every customer_id in fact_bookings must exist in dim_customer.
-- If a booking references a customer that does not exist,
-- it is called an orphaned record and will produce NULL in joins.
-- A LEFT JOIN is used here because it keeps all rows from fact_bookings,
-- even those without a match. The WHERE filters to show only non-matches.

SELECT
    fb.booking_id,
    fb.customer_id
FROM fact_bookings fb
LEFT JOIN dim_customer dc ON fb.customer_id = dc.customer_id
WHERE dc.customer_id IS NULL;


-- Query 8: Find properties that have never been booked
-- Purpose:
-- A LEFT JOIN from dim_property to fact_bookings keeps all properties,
-- including those with no bookings at all.
-- Filtering WHERE fb.booking_id IS NULL isolates the ones never booked.
-- This is one of the most common LEFT JOIN interview questions.

SELECT
    dp.property_id,
    dp.property_type,
    dp.location_city,
    dp.location_country,
    dp.price_per_night
FROM dim_property dp
LEFT JOIN fact_bookings fb ON dp.property_id = fb.property_id
WHERE fb.booking_id IS NULL
ORDER BY dp.price_per_night DESC;


-- =====================================================
-- SECTION 3: CORE ANALYSIS QUERIES
-- =====================================================
--
-- This section answers the main business questions
-- using JOINs, GROUP BY, aggregations, and HAVING.
-- =====================================================


-- Query 9: Overall platform summary
-- Purpose:
-- This gives a full financial overview of the platform in one query.
-- COUNT gives total bookings, SUM gives total revenue,
-- AVG shows the average booking value, and MIN/MAX show the range.

SELECT
    COUNT(*)                   AS total_bookings,
    ROUND(SUM(revenue), 2)     AS total_revenue,
    ROUND(AVG(revenue), 2)     AS avg_revenue,
    ROUND(MIN(revenue), 2)     AS min_revenue,
    ROUND(MAX(revenue), 2)     AS max_revenue
FROM fact_bookings;


-- Query 10: Revenue by property type
-- Purpose:
-- Joins booking data with property details to show how each
-- property type performs in total bookings and revenue.
-- avg_revenue is added to show earning efficiency, not just volume.

SELECT
    dp.property_type,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue,
    ROUND(AVG(fb.revenue), 2)      AS avg_revenue
FROM fact_bookings fb
JOIN dim_property dp ON fb.property_id = dp.property_id
GROUP BY dp.property_type
ORDER BY total_revenue DESC;


-- Query 11: Top 10 hosts by revenue
-- Purpose:
-- Identifies the highest-earning hosts on the platform.
-- superhost_flag and response_time are included to check
-- whether top earners share common traits.

SELECT
    dh.host_name,
    dh.superhost_flag,
    dh.response_time,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_host dh ON fb.host_id = dh.host_id
GROUP BY dh.host_name, dh.superhost_flag, dh.response_time
ORDER BY total_revenue DESC
LIMIT 10;


-- Query 12: Bookings and revenue by year
-- Purpose:
-- Joins bookings with the date table to show how the platform
-- grew (or changed) year by year in both volume and revenue.

SELECT
    dd.year,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_date dd ON fb.date_id = dd.date_id
GROUP BY dd.year
ORDER BY dd.year;


-- Query 13: Customer segment analysis
-- Purpose:
-- Compares the three customer segments by total bookings,
-- average spend per booking, and average stay length.
-- This shows both how often each segment books and how much they spend.

SELECT
    dc.customer_segment,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(AVG(fb.revenue), 2)      AS avg_spend,
    ROUND(AVG(fb.nights_booked), 2) AS avg_nights_booked
FROM fact_bookings fb
JOIN dim_customer dc ON fb.customer_id = dc.customer_id
GROUP BY dc.customer_segment
ORDER BY avg_spend DESC;


-- Query 14: Revenue by country (top 15)
-- Purpose:
-- Shows which countries generate the highest booking revenue.
-- Useful for understanding geographic concentration of the business.

SELECT
    dp.location_country,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_property dp ON fb.property_id = dp.property_id
GROUP BY dp.location_country
ORDER BY total_revenue DESC
LIMIT 15;

-- Query 15:
-- This query shows booking count and revenue at city and country level
-- It helps understand which locations are performing the best

SELECT
    dp.location_country,
    dp.location_city,
    
    COUNT(fb.booking_id) AS total_bookings,
    
    ROUND(SUM(fb.revenue), 2) AS total_revenue,
    
    ROUND(AVG(fb.revenue), 2) AS avg_revenue_per_booking

FROM fact_bookings fb

-- Joining property table to get location details
JOIN dim_property dp 
ON fb.property_id = dp.property_id

-- Grouping by location
GROUP BY dp.location_country, dp.location_city

-- Sorting by highest revenue
ORDER BY total_revenue DESC

-- Limiting to top 15 locations
LIMIT 15;

-- Query 16: Revenue by host response time
-- Purpose:
-- Checks whether hosts who respond faster earn more per booking.
-- This helps evaluate whether response speed affects booking quality.

SELECT
    dh.response_time,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(AVG(fb.revenue), 2)      AS avg_revenue
FROM fact_bookings fb
JOIN dim_host dh ON fb.host_id = dh.host_id
GROUP BY dh.response_time
ORDER BY avg_revenue DESC;


-- Query 17: Monthly booking trend
-- Purpose:
-- Shows bookings and revenue month by month across all years.
-- Helps identify seasonal patterns — for example, summer peaks.

SELECT
    dd.year,
    dd.month,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS monthly_revenue
FROM fact_bookings fb
JOIN dim_date dd ON fb.date_id = dd.date_id
GROUP BY dd.year, dd.month
ORDER BY dd.year, dd.month;


-- Query 18: Top 5 cities by revenue
-- Purpose:
-- Identifies which cities bring the highest total revenue.
-- City-level analysis is useful for regional marketing decisions.

SELECT
    dp.location_city,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_property dp ON fb.property_id = dp.property_id
GROUP BY dp.location_city
ORDER BY total_revenue DESC
LIMIT 5;


-- Query 19: Revenue by year and property type (multi-table join)
-- Purpose:
-- Combines time analysis and property analysis in one query.
-- Uses two JOINs — one to dim_date and one to dim_property.
-- Shows how each property type performed year by year.

SELECT
    dd.year,
    dp.property_type,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_date     dd ON fb.date_id     = dd.date_id
JOIN dim_property dp ON fb.property_id = dp.property_id
GROUP BY dd.year, dp.property_type
ORDER BY dd.year, total_revenue DESC;


-- Query 20: Property types above a revenue threshold using HAVING
-- Purpose:
-- HAVING filters groups after aggregation, unlike WHERE which filters rows.
-- This shows only property types whose total revenue exceeds 30 million.

SELECT
    dp.property_type,
    ROUND(SUM(fb.revenue), 2) AS total_revenue
FROM fact_bookings fb
JOIN dim_property dp ON fb.property_id = dp.property_id
GROUP BY dp.property_type
HAVING SUM(fb.revenue) > 30000000
ORDER BY total_revenue DESC;


-- Query 21: Top 5 customers by total spend
-- Purpose:
-- Identifies the highest-value customers on the platform.
-- customer_segment and age_group are included to show
-- which type of customer tends to be the biggest spender.

SELECT
    dc.customer_id,
    dc.first_name,
    dc.last_name,
    dc.customer_segment,
    dc.age_group,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(SUM(fb.revenue), 2)      AS total_spent
FROM fact_bookings fb
JOIN dim_customer dc ON fb.customer_id = dc.customer_id
GROUP BY dc.customer_id, dc.first_name, dc.last_name,
         dc.customer_segment, dc.age_group
ORDER BY total_spent DESC
LIMIT 5;


-- =====================================================
-- SECTION 4: INTERMEDIATE AND ADVANCED QUERIES
-- =====================================================
--
-- This section uses CASE WHEN, subqueries, CTEs,
-- and window functions (RANK, LAG, SUM OVER).
-- These are the queries that demonstrate strong SQL skills.
-- =====================================================


-- Query 22: Superhost vs regular host comparison using CASE WHEN
-- Purpose:
-- CASE WHEN converts the boolean superhost_flag into a readable label.
-- This compares Superhost and Regular Host performance side by side.
-- CASE WHEN inside SELECT is a commonly tested SQL concept.

SELECT
    CASE
        WHEN dh.superhost_flag = TRUE THEN 'Superhost'
        ELSE 'Regular Host'
    END AS host_type,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(AVG(fb.revenue), 2)      AS avg_revenue,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_host dh ON fb.host_id = dh.host_id
GROUP BY dh.superhost_flag
ORDER BY total_revenue DESC;


-- Query 23: Weekday vs weekend booking behavior using CASE WHEN
-- Purpose:
-- Uses CASE WHEN on the is_weekend boolean from dim_date
-- to compare booking volume and revenue on weekdays vs weekends.
-- This reveals whether the platform serves leisure or business travellers more.

SELECT
    CASE
        WHEN dd.is_weekend = TRUE THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(AVG(fb.revenue), 2)      AS avg_revenue,
    ROUND(SUM(fb.revenue), 2)      AS total_revenue
FROM fact_bookings fb
JOIN dim_date dd ON fb.date_id = dd.date_id
GROUP BY dd.is_weekend
ORDER BY total_bookings DESC;


-- Query 24: Rank property types by revenue using a subquery and window function
-- Purpose:
-- The inner subquery calculates total revenue per property type.
-- The outer query applies RANK() to assign a revenue rank
-- from highest to lowest. Combines subquery + window function.

SELECT
    property_type,
    total_revenue,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM (
    SELECT
        dp.property_type,
        ROUND(SUM(fb.revenue), 2) AS total_revenue
    FROM fact_bookings fb
    JOIN dim_property dp ON fb.property_id = dp.property_id
    GROUP BY dp.property_type
) sub;


-- Query 25: Hosts earning above the platform average using subquery in HAVING
-- Purpose:
-- The subquery inside HAVING calculates the overall average revenue.
-- Only hosts whose average revenue per booking exceeds this platform
-- average are returned. Combines JOIN + GROUP BY + HAVING + subquery.

SELECT
    dh.host_name,
    dh.superhost_flag,
    COUNT(fb.booking_id)           AS total_bookings,
    ROUND(AVG(fb.revenue), 2)      AS avg_revenue
FROM fact_bookings fb
JOIN dim_host dh ON fb.host_id = dh.host_id
GROUP BY dh.host_name, dh.superhost_flag
HAVING AVG(fb.revenue) > (
    SELECT AVG(revenue) FROM fact_bookings
)
ORDER BY avg_revenue DESC
LIMIT 15;


-- Query 26: Customer spending buckets using CASE WHEN inside a subquery
-- Purpose:
-- The inner subquery calculates total spend per customer,
-- then uses CASE WHEN to place each into a spending bucket.
-- The outer query summarises how many customers fall into each bucket.
-- Combines subquery + CASE WHEN + GROUP BY.

SELECT
    spend_bucket,
    COUNT(*)                         AS customer_count,
    ROUND(AVG(total_spent), 2)       AS avg_spend_in_bucket
FROM (
    SELECT
        fb.customer_id,
        ROUND(SUM(fb.revenue), 2)    AS total_spent,
        CASE
            WHEN SUM(fb.revenue) >= 10000 THEN 'High Spender'
            WHEN SUM(fb.revenue) >= 5000  THEN 'Medium Spender'
            ELSE                               'Low Spender'
        END AS spend_bucket
    FROM fact_bookings fb
    GROUP BY fb.customer_id
) customer_buckets
GROUP BY spend_bucket
ORDER BY avg_spend_in_bucket DESC;


-- Query 27: Year-over-year revenue change using CTE and LAG window function
-- Purpose:
-- This query uses two advanced SQL concepts together:
-- 1. CTE (WITH clause): calculates yearly revenue in a clean, readable block.
-- 2. LAG() window function: looks at the previous year's revenue
--    so we can calculate how much revenue changed year over year.
-- This type of query is used in real business intelligence dashboards.

WITH yearly_revenue AS (
    SELECT
        dd.year,
        ROUND(SUM(fb.revenue), 2) AS total_revenue
    FROM fact_bookings fb
    JOIN dim_date dd ON fb.date_id = dd.date_id
    GROUP BY dd.year
)
SELECT
    year,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY year)    AS prev_year_revenue,
    ROUND(
        total_revenue - LAG(total_revenue) OVER (ORDER BY year),
    2)                                         AS revenue_change,
    ROUND(
        (total_revenue - LAG(total_revenue) OVER (ORDER BY year))
        * 100.0
        / LAG(total_revenue) OVER (ORDER BY year),
    2)                                         AS growth_percentage
FROM yearly_revenue
ORDER BY year;


-- Query 28: Running total of revenue by month using CTE and SUM OVER
-- Purpose:
-- SUM() OVER with ORDER BY creates a running (cumulative) total.
-- PARTITION BY year makes the running total reset at the start of each year,
-- giving a year-to-date view of revenue accumulation month by month.

WITH monthly_revenue AS (
    SELECT
        dd.year,
        dd.month,
        ROUND(SUM(fb.revenue), 2) AS monthly_revenue
    FROM fact_bookings fb
    JOIN dim_date dd ON fb.date_id = dd.date_id
    GROUP BY dd.year, dd.month
)
SELECT
    year,
    month,
    monthly_revenue,
    ROUND(
        SUM(monthly_revenue) OVER (
            PARTITION BY year
            ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
    2) AS running_total_revenue
FROM monthly_revenue
ORDER BY year, month;


-- Query 29: Top host per country using CTE, RANK, and PARTITION BY
-- Purpose:
-- This is the most advanced query in the project.
-- It uses two CTEs chained together, a three-table JOIN,
-- and RANK() with PARTITION BY location_country.
-- PARTITION BY makes the rank restart for each country,
-- so rank 1 means the top host within that specific country.
-- The outer query filters WHERE country_rank = 1 to get only the winner per country.

WITH host_country_revenue AS (
    SELECT
        dh.host_id,
        dh.host_name,
        dh.superhost_flag,
        dp.location_country,
        COUNT(fb.booking_id)           AS total_bookings,
        ROUND(SUM(fb.revenue), 2)      AS total_revenue
    FROM fact_bookings fb
    JOIN dim_host     dh ON fb.host_id     = dh.host_id
    JOIN dim_property dp ON fb.property_id = dp.property_id
    GROUP BY dh.host_id, dh.host_name, dh.superhost_flag, dp.location_country
),
ranked_hosts AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY location_country
            ORDER BY total_revenue DESC
        ) AS country_rank
    FROM host_country_revenue
)
SELECT
    location_country,
    host_name,
    superhost_flag,
    total_bookings,
    total_revenue,
    country_rank
FROM ranked_hosts
WHERE country_rank = 1
ORDER BY total_revenue DESC;


-- =====================================================
-- SECTION 5: KEY FINDINGS AND CONCLUSIONS
-- =====================================================
--
-- Finding 1: Platform scale
-- The dataset contains approximately 50,000 bookings across 2020 to 2024.
-- Total platform revenue is around 126 million.
-- The average revenue per booking is about 2,500.
-- Revenue is distributed across 1,500 properties, 300 hosts,
-- and 5,000 unique customers.
--
-- Finding 2: Property performance
-- Villas and Houses generate the highest total and average revenue.
-- Apartments have higher booking volume but lower average revenue per booking.
-- This reflects a volume-versus-value trade-off in the property mix.
-- Properties that have never been booked (Query 8) are generally priced higher,
-- which may reduce their demand compared to other listings.
--
-- Finding 3: Host performance
-- Superhosts tend to outperform regular hosts in both total and average revenue.
-- Hosts with faster response times attract higher-value bookings.
-- The top host per country analysis (Query 29) shows that top-ranked hosts
-- are often Superhosts, indicating better performance consistency.
--
-- Finding 4: Customer behavior
-- Premium customers spend more per booking on average,
-- while Budget customers contribute through higher booking frequency.
-- The customer spending bucket analysis (Query 26) shows that most customers
-- fall into the Medium Spender category.
--
-- Finding 5: Time trends
-- Year-over-year analysis (Query 27) shows how revenue changes across years.
-- The running total query (Query 28) indicates that revenue accumulates faster
-- during mid-year months.
-- Monthly trends (Query 17) show that June through August
-- are peak booking periods, suggesting seasonal demand.
--
-- Finding 6: Geographical performance
-- Country-level analysis (Query 14) shows that revenue is concentrated
-- in a few key countries.
-- City-level analysis (Query 15) further reveals that a smaller number of cities
-- contribute a large share of total revenue.
-- Some cities generate high revenue due to high booking volume,
-- while others do so due to higher average revenue per booking.
--
-- Finding 7: Weekday vs weekend behavior
-- Weekend bookings show slightly higher average revenue per booking,
-- indicating that the platform is more actively used for leisure travel
-- rather than business purposes.
-- =====================================================
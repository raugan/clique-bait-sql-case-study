-- =============================================================================
-- Case Study #6 - Clique Bait | Solutions
-- Source: https://8weeksqlchallenge.com/case-study-6/
-- Author: raugan
-- Description: All case study questions answered, grouped by section.
--              Run clique_bait_setup.sql first to create and populate tables.
-- =============================================================================

USE clique_bait;

-- =============================================================================
-- SECTION 1: ENTERPRISE RELATIONSHIP DIAGRAM
-- =============================================================================
-- The ERD is a visual artefact, not a SQL query. It can be built at:
-- https://dbdiagram.io/
--
-- Relationships:
--   events.cookie_id      → users.cookie_id
--   events.page_id        → page_hierarchy.page_id
--   events.event_type     → event_identifier.event_type
--   page_hierarchy.product_id is used to map campaign_identifier.products
--     (products column stores a range like '1-3', not a direct FK)
-- =============================================================================


-- =============================================================================
-- SECTION 2: DIGITAL ANALYSIS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Question 2.1: How many users are there?
-- -----------------------------------------------------------------------------
SELECT
    COUNT(DISTINCT user_id) AS total_users
FROM users;


-- -----------------------------------------------------------------------------
-- Question 2.2: How many cookies does each user have on average?
-- -----------------------------------------------------------------------------
SELECT
    ROUND(AVG(cookie_count), 2) AS avg_cookies_per_user
FROM (
    SELECT
        user_id,
        COUNT(cookie_id) AS cookie_count
    FROM users
    GROUP BY user_id
) AS user_cookie_counts;


-- -----------------------------------------------------------------------------
-- Question 2.3: What is the unique number of visits by all users per month?
-- -----------------------------------------------------------------------------
SELECT
    MONTH(event_time)            AS month_number,
    MONTHNAME(event_time)        AS month_name,
    COUNT(DISTINCT visit_id)     AS unique_visits
FROM events
GROUP BY month_number, month_name
ORDER BY month_number;


-- -----------------------------------------------------------------------------
-- Question 2.4: What is the number of events for each event type?
-- -----------------------------------------------------------------------------
SELECT
    ei.event_type,
    ei.event_name,
    COUNT(*) AS event_count
FROM events e
JOIN event_identifier ei ON e.event_type = ei.event_type
GROUP BY ei.event_type, ei.event_name
ORDER BY ei.event_type;


-- -----------------------------------------------------------------------------
-- Question 2.5: What is the percentage of visits which have a purchase event?
-- -----------------------------------------------------------------------------
SELECT
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN event_type = 3 THEN visit_id END)
              / COUNT(DISTINCT visit_id),
        2
    ) AS purchase_visit_pct
FROM events;


-- -----------------------------------------------------------------------------
-- Question 2.6: What is the percentage of visits which view the checkout page
--               but do not have a purchase event?
-- -----------------------------------------------------------------------------
-- A "checkout view" means page_id = 12 with any event (it's always a Page View,
-- event_type = 1, but filtering on page_id alone is sufficient and robust).
SELECT
    ROUND(
        100.0
        * COUNT(DISTINCT CASE
            WHEN page_id = 12
             AND visit_id NOT IN (
                 SELECT DISTINCT visit_id FROM events WHERE event_type = 3
             )
            THEN visit_id
          END)
        / COUNT(DISTINCT visit_id),
        2
    ) AS checkout_no_purchase_pct
FROM events;


-- -----------------------------------------------------------------------------
-- Question 2.7: What are the top 3 pages by number of views?
-- -----------------------------------------------------------------------------
SELECT
    ph.page_name,
    COUNT(*)        AS page_views
FROM events e
JOIN page_hierarchy ph ON e.page_id = ph.page_id
WHERE e.event_type = 1   -- Page View events only
GROUP BY ph.page_name
ORDER BY page_views DESC
LIMIT 3;


-- -----------------------------------------------------------------------------
-- Question 2.8: What is the number of views and cart adds for each product
--               category?
-- -----------------------------------------------------------------------------
SELECT
    ph.product_category,
    SUM(CASE WHEN e.event_type = 1 THEN 1 ELSE 0 END) AS page_views,
    SUM(CASE WHEN e.event_type = 2 THEN 1 ELSE 0 END) AS cart_adds
FROM events e
JOIN page_hierarchy ph ON e.page_id = ph.page_id
WHERE ph.product_category IS NOT NULL
GROUP BY ph.product_category
ORDER BY page_views DESC;


-- -----------------------------------------------------------------------------
-- Question 2.9: What are the top 3 products by purchases?
-- -----------------------------------------------------------------------------
-- A product is "purchased" when it was added to cart (event_type = 2) in a
-- visit that also contains a purchase event (event_type = 3).
-- We cannot use page_id = 13 (Confirmation) alone — that page has event_type = 3
-- but no product_id. Instead we join cart-add events to visits that purchased.
WITH purchased_visits AS (
    SELECT DISTINCT visit_id
    FROM events
    WHERE event_type = 3
)
SELECT
    ph.page_name        AS product,
    COUNT(*)            AS purchase_count
FROM events e
JOIN page_hierarchy ph    ON e.page_id  = ph.page_id
JOIN purchased_visits pv  ON e.visit_id = pv.visit_id
WHERE e.event_type = 2
  AND ph.product_id IS NOT NULL
GROUP BY ph.page_name
ORDER BY purchase_count DESC
LIMIT 3;


-- =============================================================================
-- SECTION 3: PRODUCT FUNNEL ANALYSIS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Output table 1: product_funnel
--   One row per product with views, cart adds, purchases, abandoned counts.
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS product_funnel;

CREATE TABLE product_funnel AS
WITH purchased_visits AS (
    SELECT DISTINCT visit_id FROM events WHERE event_type = 3
)
SELECT
    ph.product_id,
    ph.page_name                                                           AS product_name,
    ph.product_category,
    SUM(CASE WHEN e.event_type = 1 THEN 1 ELSE 0 END)                     AS views,
    SUM(CASE WHEN e.event_type = 2 THEN 1 ELSE 0 END)                     AS cart_adds,
    -- purchased = added to cart AND the visit ended in a purchase
    SUM(CASE WHEN e.event_type = 2
              AND pv.visit_id IS NOT NULL THEN 1 ELSE 0 END)              AS purchases,
    -- abandoned = added to cart but the visit did NOT end in a purchase
    SUM(CASE WHEN e.event_type = 2
              AND pv.visit_id IS NULL     THEN 1 ELSE 0 END)              AS abandoned
FROM events e
JOIN page_hierarchy ph        ON e.page_id  = ph.page_id
LEFT JOIN purchased_visits pv ON e.visit_id = pv.visit_id
WHERE ph.product_id IS NOT NULL
GROUP BY ph.product_id, ph.page_name, ph.product_category
ORDER BY ph.product_id;


-- -----------------------------------------------------------------------------
-- Output table 2: category_funnel
--   Same metrics rolled up to product_category level.
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS category_funnel;

CREATE TABLE category_funnel AS
SELECT
    product_category,
    SUM(views)     AS views,
    SUM(cart_adds) AS cart_adds,
    SUM(purchases) AS purchases,
    SUM(abandoned) AS abandoned
FROM product_funnel
GROUP BY product_category
ORDER BY views DESC;


-- Question 3.1a: Which product had the most views?
SELECT product_name, views
FROM product_funnel
ORDER BY views DESC
LIMIT 1;

-- Question 3.1b: Which product had the most cart adds?
SELECT product_name, cart_adds
FROM product_funnel
ORDER BY cart_adds DESC
LIMIT 1;

-- Question 3.1c: Which product had the most purchases?
SELECT product_name, purchases
FROM product_funnel
ORDER BY purchases DESC
LIMIT 1;


-- -----------------------------------------------------------------------------
-- Question 3.2: Which product was most likely to be abandoned?
-- -----------------------------------------------------------------------------
-- "Most likely to be abandoned" = highest abandoned count.
-- If you want the highest abandonment rate (abandoned / cart_adds), use the
-- second query below — the distinction matters when product view volumes differ.

-- By raw count:
SELECT product_name, abandoned
FROM product_funnel
ORDER BY abandoned DESC
LIMIT 3;

-- By abandonment rate (abandoned / cart_adds):
SELECT
    product_name,
    abandoned,
    cart_adds,
    ROUND(100.0 * abandoned / cart_adds, 2) AS abandonment_rate_pct
FROM product_funnel
ORDER BY abandonment_rate_pct DESC
LIMIT 3;


-- -----------------------------------------------------------------------------
-- Question 3.3: Which product had the highest view-to-purchase percentage?
-- -----------------------------------------------------------------------------
SELECT
    product_name,
    views,
    purchases,
    ROUND(100.0 * purchases / views, 2) AS view_to_purchase_pct
FROM product_funnel
ORDER BY view_to_purchase_pct DESC
LIMIT 3;


-- -----------------------------------------------------------------------------
-- Question 3.4: What is the average conversion rate from view to cart add?
-- -----------------------------------------------------------------------------
SELECT
    ROUND(AVG(100.0 * cart_adds / views), 2) AS avg_view_to_cart_pct
FROM product_funnel;


-- -----------------------------------------------------------------------------
-- Question 3.5: What is the average conversion rate from cart add to purchase?
-- -----------------------------------------------------------------------------
SELECT
    ROUND(AVG(100.0 * purchases / cart_adds), 2) AS avg_cart_to_purchase_pct
FROM product_funnel;


-- =============================================================================
-- SECTION 4: CAMPAIGN ANALYSIS
-- =============================================================================
-- Generate a visit-level summary table: one row per unique visit_id.
--
-- NOTE: GROUP_CONCAT(...ORDER BY sequence_number) is MySQL-specific syntax.
-- The ORDER BY inside GROUP_CONCAT is not available in PostgreSQL or SQLite.
-- =============================================================================

DROP TABLE IF EXISTS campaign_analysis;

CREATE TABLE campaign_analysis AS
WITH visit_events AS (
    SELECT
        e.visit_id,
        e.cookie_id,
        MIN(e.event_time)                                                       AS visit_start_time,
        SUM(CASE WHEN e.event_type = 1 THEN 1 ELSE 0 END)                      AS page_views,
        SUM(CASE WHEN e.event_type = 2 THEN 1 ELSE 0 END)                      AS cart_adds,
        MAX(CASE WHEN e.event_type = 3 THEN 1 ELSE 0 END)                      AS purchase,
        SUM(CASE WHEN e.event_type = 4 THEN 1 ELSE 0 END)                      AS impression,
        SUM(CASE WHEN e.event_type = 5 THEN 1 ELSE 0 END)                      AS click,
        -- cart_products: comma-separated product names in cart-add order
        GROUP_CONCAT(
            CASE WHEN e.event_type = 2 THEN ph.page_name END
            ORDER BY e.sequence_number
            SEPARATOR ', '
        )                                                                       AS cart_products
    FROM events e
    JOIN page_hierarchy ph ON e.page_id = ph.page_id
    GROUP BY e.visit_id, e.cookie_id
)
SELECT
    u.user_id,
    ve.visit_id,
    ve.visit_start_time,
    ve.page_views,
    ve.cart_adds,
    ve.purchase,
    ci.campaign_name,
    ve.impression,
    ve.click,
    ve.cart_products
FROM visit_events ve
JOIN users u ON ve.cookie_id = u.cookie_id
LEFT JOIN campaign_identifier ci
       ON ve.visit_start_time BETWEEN ci.start_date AND ci.end_date
ORDER BY u.user_id, ve.visit_start_time;


-- Campaign insight queries
-- ─────────────────────────────────────────────────────────────────────────────

-- Insight 1: Purchase rate by whether the visit had an ad impression and/or click
SELECT
    impression,
    click,
    COUNT(*)                                        AS total_visits,
    SUM(purchase)                                   AS total_purchases,
    ROUND(100.0 * SUM(purchase) / COUNT(*), 2)      AS purchase_rate_pct
FROM campaign_analysis
GROUP BY impression, click
ORDER BY impression DESC, click DESC;


-- Insight 2: Purchase rate by campaign (including non-campaign visits)
SELECT
    COALESCE(campaign_name, 'No Campaign')          AS campaign,
    COUNT(*)                                        AS total_visits,
    SUM(purchase)                                   AS purchases,
    ROUND(100.0 * SUM(purchase) / COUNT(*), 2)      AS purchase_rate_pct
FROM campaign_analysis
GROUP BY campaign_name
ORDER BY purchase_rate_pct DESC;


-- Insight 3: Avg page views and cart adds — impression vs. no-impression visits
SELECT
    impression,
    ROUND(AVG(page_views), 2)   AS avg_page_views,
    ROUND(AVG(cart_adds),  2)   AS avg_cart_adds,
    ROUND(AVG(purchase),   2)   AS avg_purchase_rate
FROM campaign_analysis
GROUP BY impression;


-- Insight 4: Click uplift — among visits that had an impression,
--            did clicking lead to more purchases?
SELECT
    click,
    COUNT(*)                                        AS impression_visits,
    SUM(purchase)                                   AS purchases,
    ROUND(100.0 * SUM(purchase) / COUNT(*), 2)      AS purchase_rate_pct
FROM campaign_analysis
WHERE impression = 1
GROUP BY click
ORDER BY click DESC;


-- Insight 5: Top 5 most common cart product combinations (non-null carts)
SELECT
    cart_products,
    COUNT(*)   AS frequency
FROM campaign_analysis
WHERE cart_products IS NOT NULL
GROUP BY cart_products
ORDER BY frequency DESC
LIMIT 5;

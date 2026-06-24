-- =============================================================================
-- Case Study #6 - Clique Bait
-- Source: https://8weeksqlchallenge.com/case-study-6/
-- Author: raugan
-- Description: Database setup and raw table creation.
--              Run this file first before clique_bait_solutions.sql.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. SCHEMA
-- -----------------------------------------------------------------------------

CREATE DATABASE IF NOT EXISTS clique_bait;
USE clique_bait;

-- -----------------------------------------------------------------------------
-- 2. TABLE DEFINITIONS
-- -----------------------------------------------------------------------------

DROP TABLE IF EXISTS event_identifier;
CREATE TABLE event_identifier (
    event_type  INTEGER,
    event_name  VARCHAR(13)
);

DROP TABLE IF EXISTS campaign_identifier;
CREATE TABLE campaign_identifier (
    campaign_id   INTEGER,
    products      VARCHAR(3),
    campaign_name VARCHAR(33),
    start_date    TIMESTAMP,
    end_date      TIMESTAMP
);

DROP TABLE IF EXISTS page_hierarchy;
CREATE TABLE page_hierarchy (
    page_id          INTEGER,
    page_name        VARCHAR(14),
    product_category VARCHAR(9),
    product_id       INTEGER
);

DROP TABLE IF EXISTS users;
CREATE TABLE users (
    user_id    INTEGER,
    cookie_id  VARCHAR(6),
    start_date TIMESTAMP
);

DROP TABLE IF EXISTS events;
CREATE TABLE events (
    visit_id        VARCHAR(6),
    cookie_id       VARCHAR(6),
    page_id         INTEGER,
    event_type      INTEGER,
    sequence_number INTEGER,
    event_time      TIMESTAMP(6)
);

-- -----------------------------------------------------------------------------
-- 3. STATIC / REFERENCE DATA
--    These small lookup tables are fully documented in the case study and
--    do not require loading from DB Fiddle.
-- -----------------------------------------------------------------------------

INSERT INTO event_identifier VALUES
    (1, 'Page View'),
    (2, 'Add to Cart'),
    (3, 'Purchase'),
    (4, 'Ad Impression'),
    (5, 'Ad Click');

INSERT INTO campaign_identifier VALUES
    (1, '1-3', 'BOGOF - Fishing For Compliments',   '2020-01-01', '2020-01-14'),
    (2, '4-5', '25% Off - Living The Lux Life',     '2020-01-15', '2020-01-28'),
    (3, '6-8', 'Half Off - Treat Your Shellf(ish)', '2020-02-01', '2020-03-31');

INSERT INTO page_hierarchy VALUES
    (1,  'Home Page',      NULL,        NULL),
    (2,  'All Products',   NULL,        NULL),
    (3,  'Salmon',         'Fish',      1),
    (4,  'Kingfish',       'Fish',      2),
    (5,  'Tuna',           'Fish',      3),
    (6,  'Russian Caviar', 'Luxury',    4),
    (7,  'Black Truffle',  'Luxury',    5),
    (8,  'Abalone',        'Shellfish', 6),
    (9,  'Lobster',        'Shellfish', 7),
    (10, 'Crab',           'Shellfish', 8),
    (11, 'Oyster',         'Shellfish', 9),
    (12, 'Checkout',       NULL,        NULL),
    (13, 'Confirmation',   NULL,        NULL);

-- -----------------------------------------------------------------------------
-- 4. TRANSACTIONAL DATA (users + events)
--    Load from DB Fiddle: https://www.db-fiddle.com/f/jmnwogTsUE8hGqkZv9H7E8/17
--
--    Option A (recommended): Open the DB Fiddle link above, click the schema
--    panel, copy the INSERT statements for `users` and `events`, paste below.
--
--    Option B: If you have the CSV exports, use LOAD DATA INFILE:
--
--      LOAD DATA INFILE '/path/to/users.csv'
--      INTO TABLE users
--      FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
--      LINES TERMINATED BY '\n'
--      IGNORE 1 ROWS;
--
--      LOAD DATA INFILE '/path/to/events.csv'
--      INTO TABLE events
--      FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
--      LINES TERMINATED BY '\n'
--      IGNORE 1 ROWS;
-- -----------------------------------------------------------------------------

-- <<< PASTE users INSERT STATEMENTS HERE >>>

-- <<< PASTE events INSERT STATEMENTS HERE >>>

-- -----------------------------------------------------------------------------
-- 5. VERIFY
-- -----------------------------------------------------------------------------
-- Run these after loading data to confirm everything is in order:
--
--   SELECT COUNT(*) FROM users;                             -- should be 500
--   SELECT COUNT(*) FROM events;                           -- should be ~3,564
--   SELECT COUNT(DISTINCT visit_id) FROM events;           -- should be ~3,564
--   SELECT DISTINCT event_type FROM events ORDER BY 1;     -- 1,2,3,4,5
--   SELECT MIN(event_time), MAX(event_time) FROM events;  -- 2020-01 to 2020-05

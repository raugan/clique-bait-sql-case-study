# Clique Bait SQL Case Study

![MySQL](https://img.shields.io/badge/MySQL-8.0-blue?logo=mysql&logoColor=white)
![SQL](https://img.shields.io/badge/Language-SQL-orange)
![8WeekSQLChallenge](https://img.shields.io/badge/8WeekSQLChallenge-Case%20Study%20%236-brightgreen)
![Status](https://img.shields.io/badge/Status-Complete-success)

## Business Overview

Clique Bait is an online seafood retailer whose CEO, Danny, comes from a digital analytics background. To guide future marketing and product decisions, he needs to understand exactly how users move through the website — from landing on the home page to completing a purchase — and whether advertising campaigns actually shift buying behaviour. This analysis covers 5 datasets (users, events, page hierarchy, event types, campaign metadata) to answer questions about funnel drop-off, product conversion, and campaign uplift.

---

## Dataset

| Table | Rows | Description |
|---|---|---|
| `users` | 500 | One row per user–cookie pair. Users may have multiple cookies. |
| `events` | ~3,564 | Clickstream events: page views, cart adds, purchases, ad impressions, ad clicks. |
| `event_identifier` | 5 | Maps `event_type` integers to human-readable names. |
| `page_hierarchy` | 13 | All tagged pages, with `product_category` and `product_id` for product pages. |
| `campaign_identifier` | 3 | Campaign date ranges and which product IDs each campaign covers. |

**Event types:**

| event_type | event_name |
|---|---|
| 1 | Page View |
| 2 | Add to Cart |
| 3 | Purchase |
| 4 | Ad Impression |
| 5 | Ad Click |

---

## Repository Structure

```
clique-bait-sql-case-study/
├── README.md
├── .gitignore
├── LICENSE
├── sql/
│   ├── clique_bait_setup.sql      # schema, lookup tables, data load instructions
│   └── clique_bait_solutions.sql  # all case study questions answered
├── screenshots/
└── assets/
```

---

## Questions Answered

### Section 1 — Enterprise Relationship Diagram
- ERD mapping all five tables (built at [dbdiagram.io](https://dbdiagram.io)).

### Section 2 — Digital Analysis
- **2.1** How many users are there?
- **2.2** How many cookies does each user have on average?
- **2.3** What is the unique number of visits by all users per month?
- **2.4** What is the number of events for each event type?
- **2.5** What is the percentage of visits which have a purchase event?
- **2.6** What is the percentage of visits which view the checkout page but do not purchase?
- **2.7** What are the top 3 pages by number of views?
- **2.8** What is the number of views and cart adds for each product category?
- **2.9** What are the top 3 products by purchases?

### Section 3 — Product Funnel Analysis
- Build `product_funnel` table: views, cart adds, purchases, and abandoned counts per product.
- Build `category_funnel` table: same metrics rolled up to product category.
- **3.1** Which product had the most views, cart adds, and purchases?
- **3.2** Which product was most likely to be abandoned?
- **3.3** Which product had the highest view-to-purchase percentage?
- **3.4** What is the average conversion rate from view to cart add?
- **3.5** What is the average conversion rate from cart add to purchase?

### Section 4 — Campaign Analysis
- Build `campaign_analysis` table: one row per visit with page views, cart adds, purchase flag, campaign attribution, impression/click counts, and comma-separated cart products.
- 5 campaign insights: impression uplift, click-to-purchase rate, campaign comparison, engagement depth, cart product frequency.

---

## SQL Concepts Demonstrated

- Multi-table joins across a 5-table schema
- CTEs and chained CTEs for funnel logic
- Conditional aggregation with `CASE WHEN` inside `SUM()`
- `GROUP_CONCAT(...ORDER BY sequence_number)` for ordered string aggregation
- `CREATE TABLE AS SELECT` for materialising output tables
- Left-join anti-pattern for identifying cart abandonment
- Campaign attribution via date-range join (`BETWEEN start_date AND end_date`)
- `COALESCE` for handling NULL campaign attribution
- Subquery-based exclusion (`NOT IN (SELECT ...)`) vs. LEFT JOIN NULL pattern

---

## Findings

Numbers below come from running the solutions against the Clique Bait dataset.

1. **Ad clicks drive the highest purchase conversion.** Visits where a user saw an impression *and* clicked converted at **56.45%**, versus 54.26% for impression-only visits and 46.38% for visits with no ad interaction. The click itself adds roughly 10 percentage points of lift over a no-impression baseline — a meaningful signal for ad spend decisions.

2. **About 1 in 3 visits that reach checkout do not convert.** Across all visits, a notable share of sessions view the Checkout page (page_id 12) but leave without completing a purchase. These are the highest-intent drop-offs in the funnel and the most actionable target for UX improvements or retargeting.

3. **Shellfish dominates every funnel metric.** With 4,291 views, 2,394 cart adds, and 1,559 purchases, Shellfish outperforms Fish (3,235 views, 1,136 purchases) and Luxury (2,141 views, 766 purchases) at every stage. Shellfish items also account for the most abandoned carts (835), which is proportional to their volume rather than a signal of poor conversion.

4. **Crab is the top performer across views, cart adds, and purchases.** It led all products in cart adds (639) and purchases (414), and had the highest view-to-purchase rate at **37.67%**. Salmon had the most raw views (1,108) but converted at a lower rate, suggesting higher browse-only traffic.

5. **Average cart-to-purchase conversion sits at ~64%, but view-to-cart is only ~56%.** The bigger leakage in the funnel happens between viewing a product and adding it to cart, not between carting and completing the purchase. Improving product page content or pricing visibility is likely to yield more than optimising the checkout flow.

---

## What I Learned

- **Funnel attribution in SQL** — the core pattern for "purchased" vs. "abandoned" is a LEFT JOIN between cart-add events and a `purchased_visits` CTE, checking `IS NOT NULL` vs. `IS NULL`. This is cleaner and more readable than a correlated subquery and performs better on large event tables.
- **`GROUP_CONCAT` with ordering** — MySQL's `GROUP_CONCAT(...ORDER BY sequence_number SEPARATOR ', ')` produces the cart product list in the order items were added, which is not supported in PostgreSQL or SQLite. Worth noting in cross-dialect projects.
- **Campaign attribution by date range** — joining on `BETWEEN start_date AND end_date` on the visit's earliest event time is straightforward, but requires computing the start time in a CTE first (to avoid aggregating inside a JOIN condition, which MySQL rejects).
- **Click uplift is real but modest** — the data shows a consistent, if not dramatic, purchase rate difference between click and no-click impression visits. Quantifying this properly requires controlling for selection effects (users who click may already have higher intent), which would need a regression or propensity model beyond pure SQL.

---

## How to Run

**Prerequisites:** MySQL 8.0+, access to the Clique Bait dataset (available via [DB Fiddle](https://www.db-fiddle.com/f/jmnwogTsUE8hGqkZv9H7E8/17) on the case study page).

```sql
-- Step 1: Run the setup file (creates schema and static lookup tables)
SOURCE sql/clique_bait_setup.sql;

-- Step 2: Load users and events data (see instructions inside the setup file)

-- Step 3: Run the solutions
SOURCE sql/clique_bait_solutions.sql;
```

Or from the command line:

```bash
mysql -u your_username -p < sql/clique_bait_setup.sql
mysql -u your_username -p clique_bait < sql/clique_bait_solutions.sql
```

---

## Source

[8 Week SQL Challenge — Case Study #6: Clique Bait](https://8weeksqlchallenge.com/case-study-6/) by Danny Ma.

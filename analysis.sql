USE superstore_db;

-- =====================================================
-- SUPERSTORE SALES & PROFIT ANALYSIS (MySQL)
-- Table: superstore (9,994 order lines)
-- =====================================================

-- Q1: Overall KPIs
SELECT COUNT(*)                                        AS order_lines,
       ROUND(SUM(sales))                               AS total_sales,
       ROUND(SUM(profit))                              AS total_profit,
       ROUND(SUM(profit) / SUM(sales) * 100, 1)        AS margin_pct
FROM superstore;

-- Q2: Loss-making sub-categories
SELECT sub_category,
       ROUND(SUM(sales))  AS sales,
       ROUND(SUM(profit)) AS profit
FROM superstore
GROUP BY sub_category
HAVING SUM(profit) < 0
ORDER BY profit;

-- Q3: Profit by discount band
SELECT CASE WHEN discount = 0   THEN 'No discount'
            WHEN discount <= 0.2 THEN 'Up to 20%'
            ELSE 'Above 20%' END   AS discount_band,
       COUNT(*)                    AS order_lines,
       ROUND(SUM(profit))          AS total_profit
FROM superstore
GROUP BY discount_band
ORDER BY total_profit DESC;

-- Q4: Top 10 customers by profit
SELECT customer_name,
       ROUND(SUM(sales))  AS sales,
       ROUND(SUM(profit)) AS profit
FROM superstore
GROUP BY customer_id, customer_name
ORDER BY SUM(profit) DESC
LIMIT 10;

-- Q5: Month-over-month sales growth
WITH monthly AS (
  SELECT DATE_FORMAT(order_date, '%Y-%m') AS ym,
         SUM(sales) AS sales
  FROM superstore
  GROUP BY ym
)
SELECT ym,
       ROUND(sales) AS sales,
       ROUND((sales - LAG(sales) OVER (ORDER BY ym))
             / LAG(sales) OVER (ORDER BY ym) * 100, 1) AS mom_growth_pct
FROM monthly
ORDER BY ym;

-- Q6: Running total of sales
WITH monthly AS (
  SELECT DATE_FORMAT(order_date, '%Y-%m') AS ym,
         SUM(sales) AS sales
  FROM superstore
  GROUP BY ym
)
SELECT ym,
       ROUND(sales) AS sales,
       ROUND(SUM(sales) OVER (ORDER BY ym)) AS running_total
FROM monthly
ORDER BY ym;

-- Q7: Rank sub-categories by profit within each category
SELECT category,
       sub_category,
       ROUND(SUM(profit)) AS profit,
       RANK() OVER (PARTITION BY category ORDER BY SUM(profit) DESC) AS rank_in_category
FROM superstore
GROUP BY category, sub_category
ORDER BY category, rank_in_category;

-- Q8: States with the lowest profit margin
WITH state_perf AS (
  SELECT state, SUM(sales) AS sales, SUM(profit) AS profit
  FROM superstore
  GROUP BY state
)
SELECT state,
       ROUND(sales)  AS sales,
       ROUND(profit) AS profit,
       ROUND(profit / sales * 100, 1) AS margin_pct
FROM state_perf
ORDER BY margin_pct
LIMIT 10;

-- Q8b: Is discounting behind the loss-making states?
SELECT state,
       ROUND(AVG(discount) * 100, 1) AS avg_discount_pct,
       ROUND(SUM(CASE WHEN discount > 0.2 THEN 1 ELSE 0 END) / COUNT(*) * 100, 1) AS pct_rows_above_20,
       ROUND(SUM(profit)) AS profit
FROM superstore
WHERE state IN ('Ohio','Colorado','Tennessee','Illinois','Texas',
                'North Carolina','Pennsylvania','Arizona','Oregon','Florida')
GROUP BY state
ORDER BY avg_discount_pct DESC;

-- Q8c: Loss-making vs profitable states
WITH state_profit AS (
  SELECT state, SUM(profit) AS state_total
  FROM superstore
  GROUP BY state
)
SELECT CASE WHEN sp.state_total < 0 THEN 'Loss-making states'
            ELSE 'Profitable states' END AS state_group,
       COUNT(*) AS order_lines,
       ROUND(AVG(s.discount) * 100, 1) AS avg_discount_pct,
       ROUND(SUM(CASE WHEN s.discount > 0.2 THEN 1 ELSE 0 END) / COUNT(*) * 100, 1) AS pct_rows_above_20,
       ROUND(SUM(s.profit)) AS profit
FROM superstore s
JOIN state_profit sp ON s.state = sp.state
GROUP BY state_group;

-- Q9: Does ship mode affect profit?
SELECT ship_mode,
       COUNT(*) AS order_lines,
       ROUND(AVG(DATEDIFF(ship_date, order_date)), 1) AS avg_delivery_days,
       ROUND(SUM(profit)) AS profit,
       ROUND(SUM(profit) / SUM(sales) * 100, 1) AS margin_pct
FROM superstore
GROUP BY ship_mode
ORDER BY avg_delivery_days;

-- Q10: Profit share of the top 10% of customers
WITH cust AS (
  SELECT customer_id, SUM(profit) AS profit
  FROM superstore
  GROUP BY customer_id
),
ranked AS (
  SELECT profit,
         NTILE(10) OVER (ORDER BY profit DESC) AS decile
  FROM cust
)
SELECT ROUND(SUM(CASE WHEN decile = 1 THEN profit END) / SUM(profit) * 100, 1) AS top10pct_profit_share
FROM ranked;
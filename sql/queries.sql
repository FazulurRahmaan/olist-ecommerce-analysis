/*Question 1: Monthly orders, revenue and average order value

Here revenue = sum of item prices (excluding freight) on delivered orders.*/

USE olist;

-- Q1: Monthly orders, revenue and average order value (delivered orders only)
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY month
ORDER BY month;

/*Q2: Which product categories earn the most?*/

USE olist;

-- Q2: Top 10 product categories by revenue (delivered orders only)
SELECT COALESCE(t.product_category_name_english,
                p.product_category_name, 'unknown') AS category,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(SUM(oi.price) * 100.0 / SUM(SUM(oi.price)) OVER (), 2) AS pct_of_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation t
       ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;

/*Q3: Which states drive the most revenue?*/

/* Q3: Top 10 customer states by revenue
   Revenue = sum of item prices on delivered orders */
SELECT c.customer_state AS state,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.price), 2) AS revenue,
       ROUND(SUM(oi.price) * 100.0 / SUM(SUM(oi.price)) OVER (), 2) AS pct_of_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY revenue DESC
LIMIT 10;

/*Q4: How many orders arrive late?*/

/* Q4: Share of delivered orders that arrived late
   Late = delivered on a later date than the estimated delivery date
   Only delivered orders with a delivery date are included */
SELECT COUNT(*) AS delivered_orders,
       SUM(DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date)) AS late_orders,
       ROUND(SUM(DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date)) * 100.0 / COUNT(*), 2) AS late_pct,
       ROUND(AVG(DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)), 1) AS avg_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;
  
  /*Q5: Which states have the worst late deliveries?*/
  
  /* Q5: Top 10 customer states by late-delivery rate
   States with fewer than 500 delivered orders are excluded (too small to compare) */
SELECT c.customer_state AS state,
       COUNT(*) AS delivered_orders,
       SUM(DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)) AS late_orders,
       ROUND(SUM(DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)) * 100.0 / COUNT(*), 2) AS late_pct,
       ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC
LIMIT 10;

/*Q6: Do late deliveries get lower review scores?*/
/* Q6: Do late deliveries get lower review scores?
   Reviews reduced to one per order (the most recent one).
   Only delivered orders with a delivery date are included. */
WITH latest_review AS (
    SELECT order_id, review_score,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp DESC) AS rn
    FROM order_reviews
)
SELECT CASE WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date)
            THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*) AS orders,
       ROUND(AVG(r.review_score), 2) AS avg_review_score,
       ROUND(SUM(r.review_score <= 2) * 100.0 / COUNT(*), 2) AS pct_1_2_stars
FROM orders o
JOIN latest_review r ON o.order_id = r.order_id AND r.rn = 1
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status;

/*Q7: How many customers buy again?*/

/* Q7: Repeat purchase rate (customers counted by customer_unique_id)
   Delivered orders only */
WITH cust AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*) AS customers,
       SUM(orders > 1) AS repeat_customers,
       ROUND(SUM(orders > 1) * 100.0 / COUNT(*), 2) AS repeat_pct,
       MAX(orders) AS most_orders_by_one_customer
FROM cust;

/* Q8: Monthly cohort retention (2017 cohorts, months 0-6)
   Cohort = month of a customer's first delivered order
   month_number = months since that first order */
WITH orders_c AS (
    SELECT c.customer_unique_id,
           DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS order_month
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
first_order AS (
    SELECT customer_unique_id, MIN(order_month) AS cohort_month
    FROM orders_c
    GROUP BY customer_unique_id
)
SELECT DATE_FORMAT(f.cohort_month, '%Y-%m') AS cohort,
       TIMESTAMPDIFF(MONTH, f.cohort_month, oc.order_month) AS month_number,
       COUNT(DISTINCT oc.customer_unique_id) AS active_customers
FROM orders_c oc
JOIN first_order f ON oc.customer_unique_id = f.customer_unique_id
WHERE f.cohort_month BETWEEN '2017-01-01' AND '2017-12-01'
GROUP BY cohort, month_number
HAVING month_number <= 6
ORDER BY cohort, month_number;

/* Q9: Payment methods (delivered orders only)
   One order can use more than one payment type, so order counts can overlap.
   payment_value includes freight. */
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id) AS orders,
       ROUND(SUM(p.payment_value), 2) AS total_paid,
       ROUND(SUM(p.payment_value) / COUNT(DISTINCT p.order_id), 2) AS avg_paid_per_order,
       ROUND(AVG(p.payment_installments), 1) AS avg_installments
FROM order_payments p
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY orders DESC;
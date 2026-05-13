--create database--
CREATE DATABASE olist_ecommerce;

--create tables--
CREATE TABLE customers(
customer_id VARCHAR(100) PRIMARY KEY,
customer_unique_id VARCHAR(100),
customer_zip_code_prefix BIGINT,
customer_city VARCHAR(100),
customer_state CHAR(2)
);

CREATE TABLE orders(
order_id VARCHAR(100) PRIMARY KEY,
customer_id VARCHAR(100),
order_status VARCHAR(15),
order_purchase_timestamp TIMESTAMP,
order_approved_at TIMESTAMP,
order_delivered_carrier_date TIMESTAMP,
order_delivered_customer_date TIMESTAMP,
order_estimated_delivery_date TIMESTAMP,
FOREIGN KEY (customer_id) REFERENCES customers(customer_id) 
);

CREATE TABLE products(
product_id VARCHAR(100) PRIMARY KEY,
product_category_name VARCHAR(100),
product_category_lenght INT,
product_description_lenght INT,
product_photos_qty INT,
product_weight_g INT,
product_length_cm INT,
product_height_cm INT,
product_width_cm INT
);

CREATE TABLE sellers(
seller_id VARCHAR(100) PRIMARY KEY,
seller_zip_code_prefix INT,
seller_city VARCHAR(50),
seller_state CHAR(2)
);

CREATE TABLE order_items(
order_id VARCHAR(100),
order_item_id INT,
product_id VARCHAR(100),
seller_id VARCHAR(100),
shipping_limit_date TIMESTAMP,
price DECIMAL(10,2),
freight_value DECIMAL(10,2),
PRIMARY KEY (order_id, order_item_id),
FOREIGN KEY (order_id) REFERENCES orders(order_id),
FOREIGN KEY (product_id) REFERENCES products(product_id),
FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
);

CREATE TABLE order_payments(
order_id VARCHAR(100),
payment_sequential INT,
payment_type VARCHAR(100),
payment_installments INT,
payment_value DECIMAL(10,2),
PRIMARY KEY (order_id, payment_sequential),
FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE order_reviews(
review_id VARCHAR(100),
order_id VARCHAR(100),
review_score INT,
review_comment_title TEXT,
review_comment__message TEXT,
review_creation_date TIMESTAMP,
review_answer_timestamp TIMESTAMP,
PRIMARY KEY (order_id, review_id),
FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE category_name_translation(
product_category_name VARCHAR(100) PRIMARY KEY,
product_category_name_english VARCHAR(100)
);

--verify all tables exist--
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

--verify row counts--
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'customers', COUNT(*) FROM customers;

--KPIs Summary--
SELECT 
COUNT(DISTINCT o.order_id) AS total_orders,
COUNT(DISTINCT o.customer_id) AS total_customers,
ROUND(SUM(p.payment_value)::NUMERIC, 2) AS total_revenue,
ROUND(AVG(p.payment_value)::NUMERIC, 2) AS avg_order_value,
ROUND(AVG(r.review_score)::NUMERIC, 2) AS avg_review_score,
ROUND(AVG(EXTRACT(EPOCH FROM (
o.order_delivered_customer_date - order_purchase_timestamp))/8600)::NUMERIC,1) 
AS avg_delivery_days
FROM orders o
JOIN order_payments p ON o.order_id = p.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered';

--Monthly trends--
SELECT
DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS month_label,
COUNT(DISTINCT o.order_id) AS total_orders,
ROUND(SUM(p.payment_value)::NUMERIC, 2) AS total_revenue
FROM orders o
JOIN order_payments p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY(1,2)
ORDER BY 1;

--Top categories by revenue--
SELECT
    COALESCE(t.product_category_name_english,
             pr.product_category_name, 'Unknown') AS category,
    COUNT(oi.order_item_id) AS items_sold,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products pr ON oi.product_id = pr.product_id
LEFT JOIN category_name_translation t
                 ON pr.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY total_revenue DESC;

--Customer orders by state--
SELECT
    c.customer_state AS state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value)::NUMERIC,2) AS total_revenue
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_payments p  ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY total_orders DESC;

--Delivery status per order--
SELECT
    o.order_id,
    c.customer_state,
    ROUND(EXTRACT(EPOCH FROM (
        o.order_delivered_customer_date
        - o.order_purchase_timestamp)) / 86400) AS actual_days,
    ROUND(EXTRACT(EPOCH FROM (
        o.order_estimated_delivery_date
        - o.order_purchase_timestamp)) / 86400) AS estimated_days,
    CASE
        WHEN o.order_delivered_customer_date
           > o.order_estimated_delivery_date THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;

--Payment method breakdown--
SELECT
    payment_type,
    COUNT(*) AS txn_count,
    ROUND(AVG(payment_value)::NUMERIC,2) AS avg_value,
    ROUND(100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 1) AS pct
FROM order_payments
GROUP BY 1
ORDER BY txn_count DESC;

--Create the master view--
CREATE OR REPLACE VIEW vw_fact_orders AS
SELECT
    o.order_id,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp) AS order_month,
    EXTRACT(YEAR  FROM o.order_purchase_timestamp) AS order_year,
    TO_CHAR(o.order_purchase_timestamp, 'Month') AS month_name,
    TO_CHAR(o.order_purchase_timestamp, 'Day') AS day_name,
    EXTRACT(HOUR FROM o.order_purchase_timestamp) AS order_hour,
    oi.price, oi.freight_value,
    -- English category name with fallback
    COALESCE(t.product_category_name_english,
             pr.product_category_name, 'Unknown') AS category,
    c.customer_state, c.customer_city,
    s.seller_state,
    p.payment_type, p.payment_value,
    r.review_score,
	-- Delivery days calculated inline
    ROUND(EXTRACT(EPOCH FROM(
        o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400) AS delivery_days,
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN 'Late' ELSE 'On Time'
    END AS delivery_status
FROM orders o
LEFT JOIN order_items oi ON o.order_id   = oi.order_id
LEFT JOIN products pr ON oi.product_id = pr.product_id
LEFT JOIN sellers s ON oi.seller_id  = s.seller_id
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN category_name_translation t
                         ON pr.product_category_name = t.product_category_name
LEFT JOIN order_payments p ON o.order_id = p.order_id
                        AND p.payment_sequential = 1
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered';

--delete the vw_fact_orders--
DROP VIEW IF EXISTS vw_fact_orders;

--replace or create vw_fact_orders--
CREATE OR REPLACE VIEW vw_fact_orders AS
SELECT
    o.order_id,
    o.customer_id,                        -- ← this is what was missing
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp)        AS order_month,
    EXTRACT(YEAR  FROM o.order_purchase_timestamp)         AS order_year,
    EXTRACT(MONTH FROM o.order_purchase_timestamp)         AS order_month_num,
    TO_CHAR(o.order_purchase_timestamp, 'Month')           AS order_month_name,
    TO_CHAR(o.order_purchase_timestamp, 'Day')             AS order_day_name,
    EXTRACT(DOW  FROM o.order_purchase_timestamp)          AS order_day_num,
    EXTRACT(HOUR FROM o.order_purchase_timestamp)          AS order_hour,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.price,
    oi.freight_value,
    COALESCE(t.product_category_name_english,
             pr.product_category_name, 'Unknown')          AS category,
    c.customer_city,
    c.customer_state,
    s.seller_city,
    s.seller_state,
    p.payment_type,
    p.payment_value,
    p.payment_installments,
    r.review_score,
    ROUND(
        EXTRACT(EPOCH FROM (
            o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400) AS delivery_days,
    ROUND(
        EXTRACT(EPOCH FROM (
            o.order_estimated_delivery_date - o.order_purchase_timestamp)) / 86400) AS estimated_delivery_days,
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN 'Late' ELSE 'On Time'
    END AS delivery_status
FROM orders o
JOIN      customers c        ON o.customer_id  = c.customer_id
LEFT JOIN order_items oi     ON o.order_id     = oi.order_id
LEFT JOIN products pr        ON oi.product_id  = pr.product_id
LEFT JOIN sellers s          ON oi.seller_id   = s.seller_id
LEFT JOIN category_name_translation t ON pr.product_category_name = t.product_category_name
LEFT JOIN order_payments p ON o.order_id = p.order_id AND p.payment_sequential = 1
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered';

-- Verify customer_id is now there
SELECT order_id, customer_id, customer_state 
FROM vw_fact_orders 
LIMIT 5;

-- ============================================
-- METABASE SQL QUERIES FOR DASHBOARDS
-- ============================================
-- Copy these queries into Metabase to create visualizations
-- ============================================

-- ============================================
-- 1. MONTHLY SALES TREND (Line Chart)
-- ============================================
SELECT 
    month,
    sales
FROM monthly_sales
ORDER BY month;

-- ============================================
-- 2. TOP STATES BY SALES (Bar Chart)
-- ============================================
SELECT 
    customer_state,
    sales
FROM top_states_sales
ORDER BY sales DESC
LIMIT 10;

-- ============================================
-- 3. ORDER STATUS BREAKDOWN (Pie Chart)
-- ============================================
SELECT 
    order_status,
    COUNT(*) as order_count
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY order_count DESC;

-- ============================================
-- 4. TOTAL REVENUE (Number Card)
-- ============================================
SELECT 
    SUM(price) as total_revenue
FROM olist_order_items_dataset;

-- ============================================
-- 5. TOTAL ORDERS (Number Card)
-- ============================================
SELECT 
    COUNT(*) as total_orders
FROM olist_orders_dataset;

-- ============================================
-- 6. TOTAL CUSTOMERS (Number Card)
-- ============================================
SELECT 
    COUNT(DISTINCT customer_id) as total_customers
FROM olist_customers_dataset;

-- ============================================
-- 7. AVERAGE ORDER VALUE (Number Card)
-- ============================================
SELECT 
    AVG(order_total) as avg_order_value
FROM (
    SELECT 
        oi.order_id,
        SUM(oi.price) as order_total
    FROM olist_order_items_dataset oi
    GROUP BY oi.order_id
) order_totals;

-- ============================================
-- 8. PAYMENT TYPE DISTRIBUTION (Pie Chart)
-- ============================================
SELECT 
    payment_type,
    COUNT(*) as payment_count,
    SUM(payment_value) as total_payment_value
FROM olist_order_payments_dataset
GROUP BY payment_type
ORDER BY total_payment_value DESC;

-- ============================================
-- 9. TOP SELLING PRODUCT CATEGORIES (Bar Chart)
-- ============================================
SELECT 
    COALESCE(pt.product_category_name_english, p.product_category_name) as category,
    COUNT(DISTINCT oi.order_id) as order_count,
    SUM(oi.price) as total_sales
FROM olist_order_items_dataset oi
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation pt 
    ON p.product_category_name = pt.product_category_name
GROUP BY category
HAVING COUNT(DISTINCT oi.order_id) > 100
ORDER BY total_sales DESC
LIMIT 10;

-- ============================================
-- 10. CUSTOMER RETENTION (Repeat vs New Customers)
-- ============================================
SELECT 
    CASE 
        WHEN order_count > 1 THEN 'Repeat Customer'
        ELSE 'One-time Customer'
    END as customer_type,
    COUNT(*) as customer_count,
    SUM(total_spend) as total_revenue
FROM (
    SELECT 
        o.customer_id,
        COUNT(DISTINCT o.order_id) as order_count,
        SUM(oi.price) as total_spend
    FROM olist_orders_dataset o
    JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
    GROUP BY o.customer_id
) customer_stats
GROUP BY customer_type;

-- ============================================
-- 11. SALES BY MONTH (with Year breakdown) - Line Chart
-- ============================================
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp::timestamp) as month,
    SUM(oi.price) as monthly_sales,
    COUNT(DISTINCT o.order_id) as order_count
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY month
ORDER BY month;

-- ============================================
-- 12. DELIVERY PERFORMANCE (On-time vs Delayed)
-- ============================================
SELECT 
    CASE 
        WHEN order_delivered_customer_date::timestamp > order_estimated_delivery_date::timestamp 
        THEN 'Delayed'
        ELSE 'On Time'
    END as delivery_status,
    COUNT(*) as order_count
FROM olist_orders_dataset
WHERE order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
GROUP BY delivery_status;

-- ============================================
-- 13. TOP SELLERS BY REVENUE (Bar Chart)
-- ============================================
SELECT 
    s.seller_id,
    COUNT(DISTINCT oi.order_id) as order_count,
    SUM(oi.price) as total_sales
FROM olist_order_items_dataset oi
JOIN olist_sellers_dataset s ON oi.seller_id = s.seller_id
GROUP BY s.seller_id
ORDER BY total_sales DESC
LIMIT 10;

-- ============================================
-- 14. CUSTOMER REVIEW SCORES (Distribution)
-- ============================================
SELECT 
    review_score,
    COUNT(*) as review_count
FROM olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score DESC;

-- ============================================
-- 15. PAYMENT INSTALLMENTS ANALYSIS
-- ============================================
SELECT 
    payment_installments,
    COUNT(*) as payment_count,
    AVG(payment_value) as avg_payment_value
FROM olist_order_payments_dataset
GROUP BY payment_installments
HAVING payment_installments <= 12
ORDER BY payment_installments;

-- ============================================
-- 16. PAYMENT VALUE TRENDS (Monthly) - Line Chart
-- ============================================
SELECT 
    DATE_TRUNC('month', o.order_purchase_timestamp::timestamp) as month,
    SUM(p.payment_value) as total_payment_value,
    AVG(p.payment_value) as avg_payment_value,
    COUNT(DISTINCT p.order_id) as payment_count,
    COUNT(DISTINCT p.payment_type) as payment_types_count
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY month
ORDER BY month;

-- ============================================
-- 16b. PAYMENT VALUE TRENDS BY PAYMENT TYPE - Multi-Line Chart
-- ============================================
SELECT 
    DATE_TRUNC('month', o.order_purchase_timestamp::timestamp) as month,
    p.payment_type,
    SUM(p.payment_value) as total_payment_value,
    COUNT(*) as payment_count
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY month, p.payment_type
ORDER BY month, p.payment_type;

-- ============================================
-- 16c. PAYMENT VALUE TRENDS BY INSTALLMENTS - Line Chart
-- ============================================
SELECT 
    DATE_TRUNC('month', o.order_purchase_timestamp::timestamp) as month,
    CASE 
        WHEN p.payment_installments = 1 THEN '1 (Lump Sum)'
        WHEN p.payment_installments <= 3 THEN '2-3 Installments'
        WHEN p.payment_installments <= 6 THEN '4-6 Installments'
        WHEN p.payment_installments <= 10 THEN '7-10 Installments'
        ELSE '11+ Installments'
    END as installment_category,
    SUM(p.payment_value) as total_payment_value,
    AVG(p.payment_value) as avg_payment_value
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY month, installment_category
ORDER BY month, installment_category;

-- ============================================
-- 17. PRODUCT PRICE DISTRIBUTION (Histogram)
-- ============================================
SELECT 
    CASE 
        WHEN price < 50 THEN '0-50'
        WHEN price < 100 THEN '50-100'
        WHEN price < 200 THEN '100-200'
        WHEN price < 500 THEN '200-500'
        ELSE '500+'
    END as price_range,
    COUNT(*) as product_count
FROM olist_order_items_dataset
GROUP BY price_range
ORDER BY MIN(price);

-- ============================================
-- 19. GEOGRAPHIC SALES MAP DATA
-- ============================================
SELECT 
    c.customer_state,
    c.customer_city,
    COUNT(DISTINCT o.order_id) as order_count,
    SUM(oi.price) as total_sales
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
GROUP BY c.customer_state, c.customer_city
ORDER BY total_sales DESC
LIMIT 20;

-- ============================================
-- 20. MONTHLY CUSTOMER GROWTH
-- ============================================
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp::timestamp) as month,
    COUNT(DISTINCT customer_id) as new_customers
FROM olist_orders_dataset
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY month
ORDER BY month;

-- ============================================
-- 21. ORDER FULFILLMENT TIMELINE
-- ============================================
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp::timestamp) as month,
    AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date::timestamp - order_purchase_timestamp::timestamp))/86400) as avg_delivery_days
FROM olist_orders_dataset
WHERE order_delivered_customer_date IS NOT NULL
    AND order_purchase_timestamp IS NOT NULL
GROUP BY month
ORDER BY month;

-- ============================================
-- 22. FREIGHT VALUE ANALYSIS
-- ============================================
SELECT 
    CASE 
        WHEN freight_value < 10 THEN '0-10'
        WHEN freight_value < 20 THEN '10-20'
        WHEN freight_value < 50 THEN '20-50'
        ELSE '50+'
    END as freight_range,
    COUNT(*) as order_count,
    AVG(freight_value) as avg_freight
FROM olist_order_items_dataset
GROUP BY freight_range
ORDER BY MIN(freight_value);


-- C1
SELECT
    cl.city,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct,
    ROUND(AVG(o.delivery_minutes), 2) AS avg_delivery_minutes
FROM orders o
JOIN dark_stores ds
    ON o.store_id = ds.store_id
JOIN clusters cl
    ON ds.cluster_id = cl.cluster_id
GROUP BY cl.city;

-- C2
SELECT
    order_hour,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(within_10_min) / COUNT(*), 1) AS compliance_pct,
    ROUND(AVG(delivery_minutes), 2) AS avg_delivery_minutes
FROM orders
GROUP BY order_hour
ORDER BY order_hour;

 
SELECT
    cl.cluster_name,
    cl.city,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct,
    ROUND(AVG(o.delivery_minutes), 2) AS avg_delivery_minutes
FROM orders o
JOIN dark_stores ds
    ON o.store_id = ds.store_id
JOIN clusters cl
    ON ds.cluster_id = cl.cluster_id
GROUP BY cl.cluster_id, cl.cluster_name, cl.city
ORDER BY compliance_pct ASC;

SELECT
    c.category_name,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct,
    ROUND(AVG(o.delivery_minutes), 2) AS avg_delivery_minutes
FROM orders o
JOIN categories c
    ON o.category_id = c.category_id
GROUP BY c.category_id, c.category_name
ORDER BY compliance_pct ASC;

WITH cell_metrics AS (
    SELECT
        cl.cluster_name,
        o.day_part,
        COUNT(*) AS orders,
        ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct
    FROM orders o
    JOIN dark_stores ds
        ON o.store_id = ds.store_id
    JOIN clusters cl
        ON ds.cluster_id = cl.cluster_id
    GROUP BY cl.cluster_name, o.day_part
    HAVING COUNT(*) >= 100
),
ranked_cells AS (
    SELECT
        cluster_name,
        day_part,
        orders,
        compliance_pct,
        RANK() OVER (ORDER BY compliance_pct ASC) AS rnk
    FROM cell_metrics
)
SELECT
    cluster_name,
    day_part,
    orders,
    compliance_pct,
    rnk
FROM ranked_cells
WHERE rnk BETWEEN 1 AND 3
ORDER BY rnk, cluster_name, day_part;

WITH cluster_compliance AS (
    SELECT
        cl.city,
        cl.cluster_name,
        COUNT(*) AS orders,
        ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct
    FROM orders o
    JOIN dark_stores ds
        ON o.store_id = ds.store_id
    JOIN clusters cl
        ON ds.cluster_id = cl.cluster_id
    GROUP BY cl.city, cl.cluster_id, cl.cluster_name
),
ranked_clusters AS (
    SELECT
        city,
        cluster_name,
        orders,
        compliance_pct,
        RANK() OVER (PARTITION BY city ORDER BY compliance_pct ASC) AS rnk
    FROM cluster_compliance
)
SELECT
    city,
    cluster_name,
    orders,
    compliance_pct
FROM ranked_clusters
WHERE rnk = 1
ORDER BY city;

WITH store_compliance AS (
    SELECT
        ds.store_id,
        ds.store_name,
        COUNT(*) AS orders,
        ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct
    FROM orders o
    JOIN dark_stores ds
        ON o.store_id = ds.store_id
    GROUP BY ds.store_id, ds.store_name
)
SELECT
    store_id,
    store_name,
    orders,
    compliance_pct
FROM store_compliance
WHERE compliance_pct < (
    SELECT ROUND(100.0 * SUM(within_10_min) / COUNT(*), 1)
    FROM orders
) - 20
ORDER BY compliance_pct ASC, store_id ASC;

SELECT
    cl.city,
    o.order_week,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct
FROM orders o
JOIN dark_stores ds
    ON o.store_id = ds.store_id
JOIN clusters cl
    ON ds.cluster_id = cl.cluster_id
GROUP BY cl.city, o.order_week
ORDER BY cl.city, o.order_week;

SELECT
    cl.cluster_name,
    o.day_part,
    COUNT(*) AS late_orders,
    ROUND(SUM(o.order_value_inr), 2) AS late_order_value_inr
FROM orders o
JOIN dark_stores ds
    ON o.store_id = ds.store_id
JOIN clusters cl
    ON ds.cluster_id = cl.cluster_id
WHERE o.within_10_min = 0
GROUP BY cl.cluster_name, o.day_part
ORDER BY late_orders DESC
LIMIT 3;

-- C9b
SELECT
    COUNT(*) AS total_late_orders
FROM orders
WHERE within_10_min = 0;

-- C10(a)
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_order_id,
    COUNT(DISTINCT store_id) AS distinct_store_id,
    COUNT(DISTINCT category_id) AS distinct_category_id,
    COUNT(DISTINCT order_hour) AS distinct_order_hour,
    COUNT(DISTINCT day_part) AS distinct_day_part
FROM orders;

-- C10(b)
CREATE INDEX idx_orders_store_hour
ON orders (store_id, order_hour);

SHOW INDEX FROM orders;


-- C10(c)
EXPLAIN SELECT * FROM orders WHERE store_id = 5;
EXPLAIN SELECT * FROM orders WHERE store_id = 5 AND order_hour = 19;
EXPLAIN SELECT * FROM orders WHERE order_hour = 19;


-- D1-H2
SELECT
    CASE
        WHEN cat.category_name = 'Fresh Produce'
         AND NOT (cl.cluster_name = 'Koramangala-HSR' AND o.day_part = 'Afternoon')
        THEN 'Fresh Produce (outside Koramangala-HSR Afternoon)'
        ELSE 'All other orders'
    END AS order_group,
    COUNT(*) AS orders,
    ROUND(100.0 * SUM(o.within_10_min) / COUNT(*), 1) AS compliance_pct
FROM orders o
JOIN dark_stores ds ON o.store_id = ds.store_id
JOIN clusters cl ON ds.cluster_id = cl.cluster_id
JOIN categories cat ON o.category_id = cat.category_id
GROUP BY order_group;
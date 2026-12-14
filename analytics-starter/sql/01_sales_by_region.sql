-- Total revenue and number of orders for each region, biggest first
SELECT
    region,
    COUNT(*)                        AS orders,
    ROUND(SUM(quantity * price), 2) AS revenue
FROM sales
GROUP BY region
ORDER BY revenue DESC;

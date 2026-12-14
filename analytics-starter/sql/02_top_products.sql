-- Top 5 products by revenue
SELECT
    product,
    SUM(quantity)                   AS units_sold,
    ROUND(SUM(quantity * price), 2) AS revenue
FROM sales
GROUP BY product
ORDER BY revenue DESC
LIMIT 5;

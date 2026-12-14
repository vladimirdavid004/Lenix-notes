-- Revenue per day, oldest to newest (good for spotting trends)
SELECT
    order_date,
    ROUND(SUM(quantity * price), 2) AS revenue
FROM sales
GROUP BY order_date
ORDER BY order_date;

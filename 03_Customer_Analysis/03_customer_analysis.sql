-- Compare Customer Segments on total orders, net sales, average order value (AOV), and total profit
SELECT
    `Customer Segment`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Order Item Total`), 2) AS net_sales,
    ROUND(SUM(`Order Item Total`) / NULLIF(COUNT(DISTINCT `Order ID`), 0), 2) AS avg_order_value,
    ROUND(SUM(`Benefit Per Order`), 2) AS total_profit,
    ROUND(SUM(`Benefit Per Order`) / NULLIF(SUM(`Order Item Total`), 0) * 100, 2) AS profit_margin_pct
FROM `chain_data_analyst_cleaning`
GROUP BY `Customer Segment`
ORDER BY total_profit DESC;

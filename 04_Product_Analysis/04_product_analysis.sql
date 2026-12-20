-- Analyse total profit by product
SELECT
    `Product Name`,
    ROUND(SUM(`Benefit Per Order`), 2) AS total_profit,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(AVG(`Benefit Per Order`), 2) AS avg_profit_per_order,
    CASE
        WHEN SUM(`Benefit Per Order`) > 0 THEN 'Profitable'
        WHEN SUM(`Benefit Per Order`) < 0 THEN 'Loss-making'
        ELSE 'Break-even'
    END AS profit_status
FROM `chain_data_analyst_cleaning`
WHERE `Benefit Per Order` IS NOT NULL
GROUP BY `Product Name`
ORDER BY total_profit DESC;

-- Analyse the relationship between discount levels, sales volume and profitability
SELECT
    CASE
        WHEN `Order Item Discount Rate` < 0.10 THEN 'Low Discount (<10%)'
        WHEN `Order Item Discount Rate` < 0.20 THEN 'Medium Discount (10%-19%)'
        WHEN `Order Item Discount Rate` < 0.30 THEN 'High Discount (20%-29%)'
        ELSE 'Very High Discount (30%+)'
    END AS discount_level,
    COUNT(*) AS total_order_items,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(AVG(`Order Item Discount Rate`) * 100, 2) AS avg_discount_percentage,
    ROUND(SUM(`Sales`), 2) AS total_sales,
    ROUND(SUM(`Benefit Per Order`), 2) AS total_profit,
    ROUND(AVG(`Sales`), 2) AS avg_sales_per_item,
    ROUND(AVG(`Benefit Per Order`), 2) AS avg_profit_per_item
FROM `chain_data_analyst_cleaning`
WHERE `Order Item Discount Rate` IS NOT NULL
  AND `Sales` IS NOT NULL
  AND `Benefit Per Order` IS NOT NULL
GROUP BY discount_level
ORDER BY avg_discount_percentage;

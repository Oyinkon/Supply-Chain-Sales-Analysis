-- ============================================================================
-- 02. SALES ANALYSIS: DEPARTMENTS, MARKETS & CATEGORY MIX
-- ============================================================================

-- Department net sales, profit, and margin (%)
SELECT
    `Department Name`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Order Item Total`), 2) AS net_sales,
    ROUND(SUM(`Benefit per order`), 2) AS total_profit,
    ROUND(SUM(`Benefit per order`) / NULLIF(SUM(`Order Item Total`), 0) * 100, 2) AS profit_margin_pct
FROM `chain_data_analyst_cleaning`
GROUP BY `Department Name`
ORDER BY net_sales DESC;

-- Sales by Market
SELECT
    `Market`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Sales`), 2) AS total_sales,
    ROUND(AVG(`Sales`), 2) AS avg_sales
FROM `chain_data_analyst_cleaning`
GROUP BY `Market`
ORDER BY total_sales DESC;

-- Sales breakdown by Category, Department, and Market
SELECT
    `Category Name`,
    `Department Name`,
    `Market`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Sales`), 2) AS total_sales,
    ROUND(AVG(`Sales`), 2) AS avg_sales,
    ROUND(MAX(`Sales`), 2) AS max_sales
FROM `chain_data_analyst_cleaning`
GROUP BY `Category Name`, `Department Name`, `Market`
ORDER BY total_sales DESC;

-- What percentage of customer orders take longer to ship than their scheduled shipping days?
SELECT
    COUNT(DISTINCT `Order ID`) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN `Days for shipping (real)` > `Days for shipment (scheduled)`
        THEN `Order ID`
    END) AS late_orders,
    ROUND(
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` > `Days for shipment (scheduled)`
            THEN `Order ID`
        END) * 100.0
        /
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` IS NOT NULL
             AND `Days for shipment (scheduled)` IS NOT NULL
            THEN `Order ID`
        END),
        2
    ) AS late_order_percentage
FROM `chain_data_analyst_cleaning`;

-- Does First Class or Same Day actually arrive on time, or do they fail more often than Standard Class
SELECT
    `Shipping Mode`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN `Days for shipping (real)` > `Days for shipment (scheduled)`
        THEN `Order ID`
    END) AS late_orders,
    COUNT(DISTINCT CASE
        WHEN `Days for shipping (real)` <= `Days for shipment (scheduled)`
        THEN `Order ID`
    END) AS on_time_orders,
    ROUND(
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` > `Days for shipment (scheduled)`
            THEN `Order ID`
        END) * 100.0
        /
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` IS NOT NULL
             AND `Days for shipment (scheduled)` IS NOT NULL
            THEN `Order ID`
        END),
        2
    ) AS late_percentage,
    ROUND(
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` <= `Days for shipment (scheduled)`
            THEN `Order ID`
        END) * 100.0
        /
        COUNT(DISTINCT CASE
            WHEN `Days for shipping (real)` IS NOT NULL
             AND `Days for shipment (scheduled)` IS NOT NULL
            THEN `Order ID`
        END),
        2
    ) AS on_time_percentage
FROM `chain_data_analyst_cleaning`
WHERE `Days for shipping (real)` IS NOT NULL
  AND `Days for shipment (scheduled)` IS NOT NULL
GROUP BY `Shipping Mode`
ORDER BY late_percentage DESC;

-- Compare actual and scheduled shipping duration by shipping mode
WITH order_shipping AS (
    SELECT
        `Order ID`,
        `Shipping Mode`,
        MAX(`Days for shipping (real)`) AS actual_shipping_days,
        MAX(`Days for shipment (scheduled)`) AS scheduled_shipping_days
    FROM `chain_data_analyst_cleaning`
    WHERE `Days for shipping (real)` IS NOT NULL
      AND `Days for shipment (scheduled)` IS NOT NULL
    GROUP BY
        `Order ID`,
        `Shipping Mode`
)
SELECT
    `Shipping Mode`,
    COUNT(*) AS total_orders,
    COUNT(CASE WHEN actual_shipping_days > scheduled_shipping_days THEN 1 END) AS late_orders,
    ROUND(AVG(actual_shipping_days - scheduled_shipping_days), 2) AS avg_shipping_variance,
    ROUND(AVG(CASE WHEN actual_shipping_days > scheduled_shipping_days THEN actual_shipping_days - scheduled_shipping_days END), 2) AS avg_days_late,
    ROUND(COUNT(CASE WHEN actual_shipping_days > scheduled_shipping_days THEN 1 END) * 100.0 / COUNT(*), 2) AS late_percentage
FROM order_shipping
GROUP BY `Shipping Mode`
ORDER BY late_percentage DESC;

-- Check late-delivery rate across all Markets
WITH order_geo AS (
    SELECT
        `Order ID`,
        `Market`,
        MAX(CASE WHEN `Days for shipping (real)` > `Days for shipment (scheduled)` THEN 1 ELSE 0 END) AS is_late
    FROM `chain_data_analyst_cleaning`
    GROUP BY `Order ID`, `Market`
)
SELECT
    `Market`,
    COUNT(*) AS total_orders,
    SUM(is_late) AS late_orders,
    ROUND(SUM(is_late) / COUNT(*) * 100, 2) AS late_percentage
FROM order_geo
GROUP BY `Market`
ORDER BY late_percentage DESC;

-- Check late-delivery rate across all Order Regions
WITH order_geo AS (
    SELECT
        `Order ID`,
        `Order Region`,
        MAX(CASE WHEN `Days for shipping (real)` > `Days for shipment (scheduled)` THEN 1 ELSE 0 END) AS is_late
    FROM `chain_data_analyst_cleaning`
    GROUP BY `Order ID`, `Order Region`
)
SELECT
    `Order Region`,
    COUNT(*) AS total_orders,
    SUM(is_late) AS late_orders,
    ROUND(SUM(is_late) / COUNT(*) * 100, 2) AS late_percentage
FROM order_geo
GROUP BY `Order Region`
ORDER BY late_percentage DESC;

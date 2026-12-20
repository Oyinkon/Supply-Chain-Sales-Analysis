-- ============================================================================
-- 01. DATA CLEANING, SCHEMA REPAIR & QUALITY ASSURANCE
-- Table: chain_data_analyst_cleaning (cloned from chain_data_analyst_new)
-- ============================================================================

USE workfirst;
SET SQL_SAFE_UPDATES = 0;
SHOW GLOBAL VARIABLES LIKE 'local_infile';
SET GLOBAL local_infile = 1;

-- Preserve raw/staged data before transforming
CREATE TABLE `chain_data_analyst_new` LIKE `chain data analyst`;

LOAD DATA LOCAL INFILE 'C:/Users/olami/Downloads/Chain Data Analyst.csv'
INTO TABLE `chain_data_analyst_new`
CHARACTER SET latin1
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

-- Fix shifted customer address rows where Customer Zipcode = 0
UPDATE `chain_data_analyst_new`
SET
    `Customer City`    = `Customer Street`,
    `Customer Zipcode` = CAST(`Customer State` AS UNSIGNED),
    `Customer State`   = 'CA',
    `Customer Street`  = NULL
WHERE `Customer Zipcode` = 0;

CREATE TABLE `chain_data_analyst_cleaning` LIKE `chain_data_analyst_new`;
INSERT INTO `chain_data_analyst_cleaning`
SELECT * FROM `chain_data_analyst_new`;

-- Drop redundant, PII, and unused columns
ALTER TABLE `chain_data_analyst_cleaning`
    DROP COLUMN `Order Profit Per Order`,
    DROP COLUMN `Order Item Cardprod Id`,
    DROP COLUMN `Product Category Id`,
    DROP COLUMN `Product Description`,
    DROP COLUMN `Product Image`,
    DROP COLUMN `Sales per customer`,
    DROP COLUMN `Customer Email`,
    DROP COLUMN `Customer Street`,
    DROP COLUMN `Longitude`,
    DROP COLUMN `Latitude`,
    DROP COLUMN `Order Customer Id`,
    DROP COLUMN `Order Zipcode`,
    DROP COLUMN `Customer Password`;

-- Convert dates to DATETIME
UPDATE `chain_data_analyst_cleaning`
SET `order date (DateOrders)` = STR_TO_DATE(TRIM(`order date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `order date (DateOrders)` IS NOT NULL AND TRIM(`order date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `order date (DateOrders)` DATETIME;

UPDATE `chain_data_analyst_cleaning`
SET `shipping date (DateOrders)` = STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `shipping date (DateOrders)` IS NOT NULL AND TRIM(`shipping date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `shipping date (DateOrders)` DATETIME;

-- Normalize whitespace across categorical columns
UPDATE `chain_data_analyst_cleaning`
SET
    `Type`             = REGEXP_REPLACE(TRIM(`Type`), '[[:space:]]+', ' '),
    `Shipping Mode`    = REGEXP_REPLACE(TRIM(`Shipping Mode`), '[[:space:]]+', ' '),
    `Order Status`     = REGEXP_REPLACE(TRIM(`Order Status`), '[[:space:]]+', ' '),
    `Delivery Status`  = REGEXP_REPLACE(TRIM(`Delivery Status`), '[[:space:]]+', ' '),
    `Market`           = REGEXP_REPLACE(TRIM(`Market`), '[[:space:]]+', ' '),
    `Customer Segment` = REGEXP_REPLACE(TRIM(`Customer Segment`), '[[:space:]]+', ' '),
    `Category Name`    = REGEXP_REPLACE(TRIM(`Category Name`), '[[:space:]]+', ' '),
    `Department Name`  = REGEXP_REPLACE(TRIM(`Department Name`), '[[:space:]]+', ' '),
    `Product Name`     = REGEXP_REPLACE(TRIM(`Product Name`), '[[:space:]]+', ' '),
    `Order City`       = REGEXP_REPLACE(TRIM(`Order City`), '[[:space:]]+', ' '),
    `Order State`      = REGEXP_REPLACE(TRIM(`Order State`), '[[:space:]]+', ' '),
    `Order Country`    = REGEXP_REPLACE(TRIM(`Order Country`), '[[:space:]]+', ' '),
    `Order Region`     = REGEXP_REPLACE(TRIM(`Order Region`), '[[:space:]]+', ' '),
    `Customer City`    = REGEXP_REPLACE(TRIM(`Customer City`), '[[:space:]]+', ' '),
    `Customer State`   = REGEXP_REPLACE(TRIM(`Customer State`), '[[:space:]]+', ' '),
    `Customer Country` = REGEXP_REPLACE(TRIM(`Customer Country`), '[[:space:]]+', ' '),
    `Customer Fname`   = REGEXP_REPLACE(TRIM(`Customer Fname`), '[[:space:]]+', ' '),
    `Customer Lname`   = REGEXP_REPLACE(TRIM(`Customer Lname`), '[[:space:]]+', ' ');

-- Merge customer names and remove split columns
ALTER TABLE `chain_data_analyst_cleaning` ADD COLUMN `Customer Full Name` VARCHAR(150);

UPDATE `chain_data_analyst_cleaning`
SET `Customer Full Name` = NULLIF(
    TRIM(CONCAT_WS(' ', NULLIF(TRIM(`Customer Fname`), ''), NULLIF(TRIM(`Customer Lname`), ''))),
    ''
);

ALTER TABLE `chain_data_analyst_cleaning`
    DROP COLUMN `Customer Fname`,
    DROP COLUMN `Customer Lname`;

-- QA 1: Duplicate Order Item Id check
SELECT `Order Item Id`, COUNT(*) AS row_count
FROM `chain_data_analyst_cleaning`
GROUP BY `Order Item Id`
HAVING COUNT(*) > 1;

-- QA 2: Catalog vs. order-item price check
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN ABS(COALESCE(`Product Price`, 0) - COALESCE(`Order Item Product Price`, 0)) > 0.01 THEN 1 ELSE 0 END) AS mismatched_rows
FROM `chain_data_analyst_cleaning`;

-- QA 3: Date, quantity, discount, and profit sanity checks
SELECT
    SUM(CASE WHEN `shipping date (DateOrders)` < `order date (DateOrders)` THEN 1 ELSE 0 END) AS ship_before_order,
    SUM(CASE WHEN `Order Item Quantity` <= 0 THEN 1 ELSE 0 END) AS non_pos_qty,
    SUM(CASE WHEN `Product Price` <= 0 THEN 1 ELSE 0 END) AS non_pos_price,
    SUM(CASE WHEN `Days for shipping (real)` < 0 THEN 1 ELSE 0 END) AS neg_real_ship_days,
    SUM(CASE WHEN `Days for shipment (scheduled)` < 0 THEN 1 ELSE 0 END) AS neg_sched_ship_days,
    SUM(CASE WHEN `Order Item Discount Rate` < 0 OR `Order Item Discount Rate` > 1 THEN 1 ELSE 0 END) AS invalid_discount_rate,
    MIN(`Benefit per order`) AS min_profit,
    MAX(`Benefit per order`) AS max_profit
FROM `chain_data_analyst_cleaning`;

### Data Cleaning & Quality Assurance — Key Insights & Recommendations

-- Data Accuracy: No duplicate `Order Item Id` records were found, ensuring each order item is counted only once.
-- Price Consistency: No price differences were found between `Product Price` and `Order Item Product Price` across 180,519 records.
-- Recommendation: Keep raw data separate from the cleaned dataset. Perform regular checks for duplicates, price consistency, and date accuracy whenever new data is added.

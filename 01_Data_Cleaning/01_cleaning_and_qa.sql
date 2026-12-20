USE workfirst;
SHOW TABLES;
SHOW DATABASES;

SET SQL_SAFE_UPDATES = 0;

SELECT COUNT(*)
FROM `chain data analyst`;

DESCRIBE `chain data analyst`;

SHOW GLOBAL VARIABLES LIKE 'local_infile';

SET GLOBAL local_infile = 1;

CREATE TABLE `chain_data_analyst_new`
LIKE `chain data analyst`;

SHOW TABLES;

LOAD DATA LOCAL INFILE 'C:/Users/olami/Downloads/Chain Data Analyst.csv'
INTO TABLE `chain_data_analyst_new`
CHARACTER SET latin1
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n' -- or '\n' if needed
IGNORE 1 ROWS;

DESCRIBE `chain_data_analyst_new`;
SELECT *
FROM `chain_data_analyst_new`
WHERE `Customer Id` = 0 OR `Customer Zipcode` = 0;

UPDATE `chain_data_analyst_new`
SET
  `Customer City` = `Customer Street`,
  `Customer Zipcode` = CAST(`Customer State` AS UNSIGNED),
  `Customer State` = 'CA',
  `Customer Street` = NULL
WHERE `Customer Zipcode` = 0;

SELECT *
FROM `chain_data_analyst_new`;

CREATE TABLE `chain_data_analyst_cleaning`
LIKE `chain_data_analyst_new`;

INSERT INTO `chain_data_analyst_cleaning`
SELECT *
FROM `chain_data_analyst_new`;

SELECT *
FROM `chain_data_analyst_cleaning`;

SELECT `Customer Full Name`
FROM `chain_data_analyst_cleaning`;

SELECT COUNT(*) AS remaining_columns
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'chain_data_analyst_cleaning';

-- View column names, data types, nullability, and keys
DESCRIBE `chain_data_analyst_cleaning`;

SELECT DISTINCT `delivery status`
FROM `chain_data_analyst_cleaning`;

SELECT DISTINCT `Order Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Shipping Mode` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Type` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Market` FROM `chain_data_analyst_cleaning`;

WITH DUPLICATE_CTE AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY
                `Type`,
                `Shipping Mode`,
                `shipping date (DateOrders)`,
                `Sales per customer`,
                `Sales`,
                `Product Status`,
                `Product Price`,
                `Product Name`,
                `Product Image`,
                `Product Description`,
                `Product Category Id`,
                `Product Card Id`,
                `Order Zipcode`,
                `Order Status`,
                `Order State`,
                `Order Region`,
                `Order Profit Per Order`,
                `Order Item Total`,
                `Order Item Quantity`,
                `Order Item Profit Ratio`,
                `Order Item Product Price`,
                `Order Item Id`,
                `Order Item Discount Rate`,
                `Order Item Discount`,
                `Order Item Cardprod Id`,
                `Order Id`,
                `order date (DateOrders)`,
                `Order Customer Id`,
                `Order Country`,
                `Order City`,
                `Market`,
                `Longitude`,
                `Latitude`,
                `Late_delivery_risk`,
                `Department Name`,
                `Department Id`,
                `Delivery Status`,
                `Days for shipping (real)`,
                `Days for shipment (scheduled)`,
                `Customer Zipcode`,
                `Customer Street`,
                `Customer State`,
                `Customer Segment`,
                `Customer Password`,
                `Customer Lname`,
                `Customer Id`,
                `Customer Fname`,
                `Customer Email`,
                `Customer Country`,
                `Customer City`,
                `Category Name`,
                `Category Id`,
                `Benefit per order`
        ) AS row_num
    FROM `chain_data_analyst_cleaning`
)
SELECT *
FROM DUPLICATE_CTE
WHERE row_num > 1;

-- Check for duplicate Order Item Id values
SELECT
    `Order Item Id`,
    COUNT(*) AS row_count
FROM `chain_data_analyst_cleaning`
GROUP BY `Order Item Id`
HAVING COUNT(*) > 1
ORDER BY row_count DESC;

-- Does Product Price and Order Item Product Price ever differ
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN ABS(COALESCE(`Product Price`, 0) - COALESCE(`Order Item Product Price`, 0)) > 0.01
    THEN 1 ELSE 0 END) AS mismatched_rows
FROM `chain_data_analyst_cleaning`;

-- Drop duplicate, empty, and non-essential columns from the cleaning table to keep only relevant analytical fields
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

SELECT `order date (DateOrders)`, `shipping date (DateOrders)`
FROM `chain_data_analyst_cleaning`
LIMIT 10;

-- Check whether any non-blank dates fail to parse with this format
SELECT
    `order date (DateOrders)` AS raw_val,
    STR_TO_DATE(`order date (DateOrders)`, '%d/%m/%Y') AS parsed_val
FROM `chain_data_analyst_cleaning`
WHERE `order date (DateOrders)` IS NOT NULL
  AND `order date (DateOrders)` != ''
  AND STR_TO_DATE(`order date (DateOrders)`, '%d/%m/%Y') IS NULL
LIMIT 20;

-- Preview raw date text alongside parsed date to verify format before updating the table
SELECT
    `order date (DateOrders)` AS raw_date,
    STR_TO_DATE(`order date (DateOrders)`, '%m/%d/%Y %H:%i') AS sql_date
FROM `chain_data_analyst_cleaning`
LIMIT 20;

-- Parse text timestamps into MySQL DATETIME format and change column data type
UPDATE `chain_data_analyst_cleaning`
SET `order date (DateOrders)` = STR_TO_DATE(TRIM(`order date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `order date (DateOrders)` IS NOT NULL
  AND TRIM(`order date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `order date (DateOrders)` DATETIME;

-- Preview shipping date values and check if any non-empty rows fail %m/%d/%Y %H:%i
SELECT
    `shipping date (DateOrders)` AS raw_ship_date,
    STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i') AS parsed_ship_date
FROM `chain_data_analyst_cleaning`
LIMIT 20;

SELECT
    `shipping date (DateOrders)` AS raw_ship_date
FROM `chain_data_analyst_cleaning`
WHERE `shipping date (DateOrders)` IS NOT NULL
  AND TRIM(`shipping date (DateOrders)`) != ''
  AND STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i') IS NULL
LIMIT 20;

-- Convert shipping date text to DATETIME and update column type
UPDATE `chain_data_analyst_cleaning`
SET `shipping date (DateOrders)` = STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `shipping date (DateOrders)` IS NOT NULL
  AND TRIM(`shipping date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `shipping date (DateOrders)` DATETIME;

SELECT
    `Shipping Mode`,
    `Order Status`,
    `Delivery Status`,
    `Market`,
    `Customer Segment`,
    `Category Name`,
    `Product Name`
FROM `chain_data_analyst_cleaning`
WHERE
    `Shipping Mode` != TRIM(`Shipping Mode`)
    OR `Order Status` != TRIM(`Order Status`)
    OR `Delivery Status` != TRIM(`Delivery Status`)
    OR `Market` != TRIM(`Market`)
    OR `Customer Segment` != TRIM(`Customer Segment`)
    OR `Category Name` != TRIM(`Category Name`)
    OR `Product Name` != TRIM(`Product Name`)
LIMIT 25;

UPDATE `chain_data_analyst_cleaning`
SET
    `Type` = REGEXP_REPLACE(TRIM(`Type`), '[[:space:]]+', ' '),
    `Shipping Mode` = REGEXP_REPLACE(TRIM(`Shipping Mode`), '[[:space:]]+', ' '),
    `Order Status` = REGEXP_REPLACE(TRIM(`Order Status`), '[[:space:]]+', ' '),
    `Delivery Status` = REGEXP_REPLACE(TRIM(`Delivery Status`), '[[:space:]]+', ' '),
    `Market` = REGEXP_REPLACE(TRIM(`Market`), '[[:space:]]+', ' '),
    `Customer Segment` = REGEXP_REPLACE(TRIM(`Customer Segment`), '[[:space:]]+', ' '),
    `Category Name` = REGEXP_REPLACE(TRIM(`Category Name`), '[[:space:]]+', ' '),
    `Department Name` = REGEXP_REPLACE(TRIM(`Department Name`), '[[:space:]]+', ' '),
    `Product Name` = REGEXP_REPLACE(TRIM(`Product Name`), '[[:space:]]+', ' '),
    `Order City` = REGEXP_REPLACE(TRIM(`Order City`), '[[:space:]]+', ' '),
    `Order State` = REGEXP_REPLACE(TRIM(`Order State`), '[[:space:]]+', ' '),
    `Order Country` = REGEXP_REPLACE(TRIM(`Order Country`), '[[:space:]]+', ' '),
    `Order Region` = REGEXP_REPLACE(TRIM(`Order Region`), '[[:space:]]+', ' '),
    `Customer City` = REGEXP_REPLACE(TRIM(`Customer City`), '[[:space:]]+', ' '),
    `Customer State` = REGEXP_REPLACE(TRIM(`Customer State`), '[[:space:]]+', ' '),
    `Customer Country` = REGEXP_REPLACE(TRIM(`Customer Country`), '[[:space:]]+', ' '),
    `Customer Fname` = REGEXP_REPLACE(TRIM(`Customer Fname`), '[[:space:]]+', ' '),
    `Customer Lname` = REGEXP_REPLACE(TRIM(`Customer Lname`), '[[:space:]]+', ' ');

-- Check for NULLs, blank strings, negative quantities/shipping days, or shipping dates before order dates
SELECT
    SUM(CASE WHEN `Order Id` IS NULL THEN 1 ELSE 0 END) AS null_order_id,
    SUM(CASE WHEN `Customer Id` IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN `Order Item Quantity` <= 0 THEN 1 ELSE 0 END) AS non_pos_qty,
    SUM(CASE WHEN `Days for shipping (real)` < 0 THEN 1 ELSE 0 END) AS neg_real_ship_days,
    SUM(CASE WHEN `shipping date (DateOrders)` < `order date (DateOrders)` THEN 1 ELSE 0 END) AS ship_before_order
FROM `chain_data_analyst_cleaning`;

-- Preview combined customer names before adding or updating a column
SELECT
    `Customer Fname`,
    `Customer Lname`,
    TRIM(CONCAT_WS(' ', NULLIF(TRIM(`Customer Fname`), ''), NULLIF(TRIM(`Customer Lname`), ''))) AS `Customer Full Name`
FROM `chain_data_analyst_cleaning`
LIMIT 20;

-- Add Customer Full Name column and populate it with trimmed first and last names
ALTER TABLE `chain_data_analyst_cleaning`
ADD COLUMN `Customer Full Name` VARCHAR(150);

UPDATE `chain_data_analyst_cleaning`
SET `Customer Full Name` = NULLIF(
    TRIM(CONCAT_WS(' ', NULLIF(TRIM(`Customer Fname`), ''), NULLIF(TRIM(`Customer Lname`), ''))),
    ''
);

SELECT *
FROM chain_data_analyst_cleaning;

-- Verify Customer Full Name has populated values before dropping Fname and Lname
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN `Customer Full Name` IS NOT NULL AND `Customer Full Name` != '' THEN 1 ELSE 0 END) AS populated_names
FROM `chain_data_analyst_cleaning`;

ALTER TABLE `chain_data_analyst_cleaning`
	DROP COLUMN `Customer Fname`,
	DROP COLUMN `Customer Lname`;

-- Check for impossible dates, negative quantities/shipping days, and extreme profit/discount values
SELECT
    SUM(CASE WHEN `shipping date (DateOrders)` < `order date (DateOrders)` THEN 1 ELSE 0 END) AS ship_before_order,
    SUM(CASE WHEN `Order Item Quantity` <= 0 THEN 1 ELSE 0 END) AS non_pos_qty,
    SUM(CASE WHEN `Product Price` <= 0 THEN 1 ELSE 0 END) AS non_pos_price,
    SUM(CASE WHEN `Days for shipping (real)` < 0 THEN 1 ELSE 0 END) AS neg_real_ship_days,
    SUM(CASE WHEN `Days for shipment (scheduled)` < 0 THEN 1 ELSE 0 END) AS neg_sched_ship_days,
    SUM(CASE WHEN `Order Item Discount Rate` < 0 OR `Order Item Discount Rate` > 1 THEN 1 ELSE 0 END) AS invalid_discount_rate,
    MIN(`Benefit Per Order`) AS min_profit,
    MAX(`Benefit Per Order`) AS max_profit
FROM `chain_data_analyst_cleaning`;

-- Check missing values and blank strings in key columns
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN `Customer Zipcode` IS NULL THEN 1 ELSE 0 END) AS missing_cust_zip,
    SUM(CASE WHEN `Customer Full Name` IS NULL THEN 1 ELSE 0 END) AS missing_cust_name,
    SUM(CASE WHEN `Order City` IS NULL OR TRIM(`Order City`) = '' THEN 1 ELSE 0 END) AS missing_order_city,
    SUM(CASE WHEN `Product Name` IS NULL OR TRIM(`Product Name`) = '' THEN 1 ELSE 0 END) AS missing_product_name
FROM `chain_data_analyst_cleaning`;

-- Check distinct values in key categorical columns
SELECT DISTINCT `Order Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Delivery Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Shipping Mode` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Type` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Market` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Customer Segment` FROM `chain_data_analyst_cleaning`;

SELECT
    COUNT(*) AS total_rows,
	COUNT(`order id`) AS total_id
FROM `chain_data_analyst_cleaning`;

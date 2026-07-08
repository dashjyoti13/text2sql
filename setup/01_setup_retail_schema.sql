-- ============================================================
-- Text-to-SQL Assistant: Retail Domain Setup
-- Creates warehouse, database, schema, and synthetic retail data
-- ============================================================

-- 1. Warehouse (XS = cheapest, auto-suspends fast)
CREATE WAREHOUSE IF NOT EXISTS TEXT2SQL_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

USE WAREHOUSE TEXT2SQL_WH;

-- 2. Database and schema
CREATE DATABASE IF NOT EXISTS RETAIL_DEMO;
USE DATABASE RETAIL_DEMO;
CREATE SCHEMA IF NOT EXISTS CRM;
USE SCHEMA CRM;

-- 3. Tables
CREATE OR REPLACE TABLE CUSTOMERS (
    CUSTOMER_ID     INTEGER,
    FIRST_NAME      STRING,
    LAST_NAME       STRING,
    EMAIL           STRING,
    REGION          STRING,
    SIGNUP_DATE     DATE,
    CUSTOMER_TIER   STRING  -- Bronze/Silver/Gold/Platinum
);

CREATE OR REPLACE TABLE PRODUCTS (
    PRODUCT_ID      INTEGER,
    PRODUCT_NAME    STRING,
    CATEGORY        STRING,
    UNIT_PRICE      NUMBER(10,2),
    IN_STOCK        BOOLEAN
);

CREATE OR REPLACE TABLE ORDERS (
    ORDER_ID        INTEGER,
    CUSTOMER_ID     INTEGER,
    ORDER_DATE      DATE,
    STATUS          STRING,  -- Placed/Shipped/Delivered/Cancelled/Returned
    CHANNEL         STRING   -- Web/Mobile/Store
);

CREATE OR REPLACE TABLE ORDER_ITEMS (
    ORDER_ITEM_ID   INTEGER,
    ORDER_ID        INTEGER,
    PRODUCT_ID      INTEGER,
    QUANTITY        INTEGER,
    UNIT_PRICE      NUMBER(10,2)
);

-- 4. Synthetic data: CUSTOMERS (1,000 rows)
INSERT INTO CUSTOMERS
SELECT
    SEQ4() + 1 AS CUSTOMER_ID,
    ARRAY_CONSTRUCT('Amit','Priya','John','Maria','Wei','Fatima','Carlos','Emma','Raj','Lucia',
                     'David','Sara','Kenji','Olga','Sam','Nina','Tom','Ana','Ravi','Linda')[UNIFORM(0,19,RANDOM())] AS FIRST_NAME,
    ARRAY_CONSTRUCT('Sharma','Patel','Smith','Garcia','Chen','Khan','Silva','Brown','Kumar','Rossi',
                     'Lee','Kim','Nguyen','Ivanov','Jones','Wilson','Taylor','Martin','Singh','Clark')[UNIFORM(0,19,RANDOM())] AS LAST_NAME,
    'customer' || (SEQ4()+1) || '@example.com' AS EMAIL,
    ARRAY_CONSTRUCT('West','East','Midwest','South','International')[UNIFORM(0,4,RANDOM())] AS REGION,
    DATEADD(day, -UNIFORM(1,1460,RANDOM()), CURRENT_DATE()) AS SIGNUP_DATE,
    ARRAY_CONSTRUCT('Bronze','Silver','Gold','Platinum')[UNIFORM(0,3,RANDOM())] AS CUSTOMER_TIER
FROM TABLE(GENERATOR(ROWCOUNT => 1000));

-- 5. Synthetic data: PRODUCTS (50 rows)
INSERT INTO PRODUCTS
SELECT
    SEQ4() + 1 AS PRODUCT_ID,
    'Product ' || (SEQ4()+1) AS PRODUCT_NAME,
    ARRAY_CONSTRUCT('Electronics','Apparel','Home & Kitchen','Sports','Beauty','Toys','Books','Grocery')[UNIFORM(0,7,RANDOM())] AS CATEGORY,
    ROUND(UNIFORM(5,500,RANDOM()) + UNIFORM(0,99,RANDOM())/100, 2) AS UNIT_PRICE,
    UNIFORM(0,10,RANDOM()) > 1 AS IN_STOCK
FROM TABLE(GENERATOR(ROWCOUNT => 50));

-- 6. Synthetic data: ORDERS (5,000 rows)
INSERT INTO ORDERS
SELECT
    SEQ4() + 1 AS ORDER_ID,
    UNIFORM(1,1000,RANDOM()) AS CUSTOMER_ID,
    DATEADD(day, -UNIFORM(1,730,RANDOM()), CURRENT_DATE()) AS ORDER_DATE,
    ARRAY_CONSTRUCT('Placed','Shipped','Delivered','Cancelled','Returned')[UNIFORM(0,4,RANDOM())] AS STATUS,
    ARRAY_CONSTRUCT('Web','Mobile','Store')[UNIFORM(0,2,RANDOM())] AS CHANNEL
FROM TABLE(GENERATOR(ROWCOUNT => 5000));

-- 7. Synthetic data: ORDER_ITEMS (~15,000 rows, 1-4 items per order)
INSERT INTO ORDER_ITEMS
SELECT
    SEQ4() + 1 AS ORDER_ITEM_ID,
    UNIFORM(1,5000,RANDOM()) AS ORDER_ID,
    UNIFORM(1,50,RANDOM()) AS PRODUCT_ID,
    UNIFORM(1,5,RANDOM()) AS QUANTITY,
    ROUND(UNIFORM(5,500,RANDOM()) + UNIFORM(0,99,RANDOM())/100, 2) AS UNIT_PRICE
FROM TABLE(GENERATOR(ROWCOUNT => 15000));

-- 8. Quick sanity check
SELECT 'CUSTOMERS' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM CUSTOMERS
UNION ALL SELECT 'PRODUCTS', COUNT(*) FROM PRODUCTS
UNION ALL SELECT 'ORDERS', COUNT(*) FROM ORDERS
UNION ALL SELECT 'ORDER_ITEMS', COUNT(*) FROM ORDER_ITEMS;

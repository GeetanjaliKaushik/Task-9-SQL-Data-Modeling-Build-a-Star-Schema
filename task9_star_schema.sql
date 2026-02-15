SELECT COUNT(*) FROM retail_sales;
use retail_sales;
# Create Dimension Tables (PKs)
select * from retail_sales;
CREATE TABLE dim_customer (
    customer_key INT AUTO_INCREMENT PRIMARY KEY,
    customer_id  VARCHAR(20) NOT NULL UNIQUE,
    gender       VARCHAR(10),
    age          INT
);

CREATE TABLE dim_date (
    date_key INT AUTO_INCREMENT PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    year INT,
    month INT,
    month_name VARCHAR(15),
    quarter INT,
    day INT,
    day_name VARCHAR(15)
);

CREATE TABLE dim_region (
    region_key INT AUTO_INCREMENT PRIMARY KEY,
    region_name VARCHAR(30) NOT NULL UNIQUE
);

# Create Fact Table
CREATE TABLE fact_sales (
    sales_key BIGINT AUTO_INCREMENT PRIMARY KEY,

    transaction_id INT NOT NULL,

    date_key INT NOT NULL,
    customer_key INT NOT NULL,
    product_key INT NOT NULL,
    region_key INT NOT NULL,

    quantity INT,
    price_per_unit DECIMAL(10,2),
    total_amount DECIMAL(12,2),

    FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    FOREIGN KEY (product_key) REFERENCES dim_product(product_key),
    FOREIGN KEY (region_key) REFERENCES dim_region(region_key)
);

# Insert DISTINCT values into Dimensions
INSERT INTO dim_customer (customer_id, gender, age)
SELECT DISTINCT Customer_ID, Gender, Age
FROM retail_sales
WHERE Customer_ID IS NOT NULL;

INSERT INTO dim_date (full_date, year, month, month_name, quarter, day, day_name)
SELECT DISTINCT
    STR_TO_DATE(Date, '%d-%m-%Y') AS full_date,
    YEAR(STR_TO_DATE(Date, '%d-%m-%Y')) AS year,
    MONTH(STR_TO_DATE(Date, '%d-%m-%Y')) AS month,
    MONTHNAME(STR_TO_DATE(Date, '%d-%m-%Y')) AS month_name,
    QUARTER(STR_TO_DATE(Date, '%d-%m-%Y')) AS quarter,
    DAY(STR_TO_DATE(Date, '%d-%m-%Y')) AS day,
    DAYNAME(STR_TO_DATE(Date, '%d-%m-%Y')) AS day_name
FROM retail_sales
WHERE Date IS NOT NULL;

INSERT INTO dim_region (region_name)
SELECT DISTINCT Region
FROM retail_sales
WHERE Region IS NOT NULL;

# Insert Transactions into Fact (Mapped to Dimension IDs)
INSERT INTO fact_sales (
    transaction_id, date_key, customer_key, product_key, region_key,
    quantity, price_per_unit, total_amount
)
SELECT
    s.Transaction_ID,
    d.date_key,
    c.customer_key,
    p.product_key,
    r.region_key,
    s.Quantity,
    s.Price_per_unit,
    s.Total_Amount
FROM retail_sales s
JOIN dim_date d
  ON d.full_date = STR_TO_DATE(s.Date, '%d-%m-%Y')
JOIN dim_customer c
  ON c.customer_id = s.Customer_ID
JOIN dim_product p
  ON p.product_category = s.Product_Category
JOIN dim_region r
  ON r.region_name = s.Region;

# Create Indexes on Join Keys
CREATE INDEX idx_fact_date     ON fact_sales(date_key);
CREATE INDEX idx_fact_customer ON fact_sales(customer_key);
CREATE INDEX idx_fact_product  ON fact_sales(product_key);
CREATE INDEX idx_fact_region   ON fact_sales(region_key);

# Create Indexes on Join Keys
# A) Revenue by Region
SELECT r.region_name,
       SUM(f.total_amount) AS revenue
FROM fact_sales f
JOIN dim_region r ON f.region_key = r.region_key
GROUP BY r.region_name
ORDER BY revenue DESC;

# B) Revenue by Product Category
SELECT p.product_category,
       SUM(f.total_amount) AS revenue
FROM fact_sales f
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.product_category
ORDER BY revenue DESC;

# C) Monthly Revenue Trend
SELECT d.year, d.month, d.month_name,
       SUM(f.total_amount) AS revenue
FROM fact_sales f
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

# D) Top 10 Customers by Spend
SELECT c.customer_id,
       SUM(f.total_amount) AS total_spend
FROM fact_sales f
JOIN dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.customer_id
ORDER BY total_spend DESC
LIMIT 10;

# 9) Validate Counts + Missing Key Matches
# A) Count check (staging vs fact)
SELECT (SELECT COUNT(*) FROM retail_sales) AS staging_rows,
       (SELECT COUNT(*) FROM fact_sales)   AS fact_rows;
       
# B) Missing matches should be 0
SELECT COUNT(*) AS missing_customer
FROM retail_sales s
LEFT JOIN dim_customer c ON c.customer_id = s.Customer_ID
WHERE c.customer_key IS NULL;

SELECT COUNT(*) AS missing_product
FROM retail_sales s
LEFT JOIN dim_product p ON p.product_category = s.Product_Category
WHERE p.product_key IS NULL;

SELECT COUNT(*) AS missing_date
FROM retail_sales s
LEFT JOIN dim_date d ON d.full_date = STR_TO_DATE(s.Date, '%d-%m-%Y')
WHERE d.date_key IS NULL;

SELECT COUNT(*) AS missing_region
FROM retail_sales s
LEFT JOIN dim_region r ON r.region_name = s.Region
WHERE r.region_key IS NULL;

SELECT r.region_name,
       SUM(f.total_amount) AS revenue
FROM fact_sales f
JOIN dim_region r ON f.region_key = r.region_key
GROUP BY r.region_name
ORDER BY revenue DESC
INTO OUTFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/analysis_outputs.csv'
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n';










/*
=============================================================
Create Database and Schemas
=============================================================
Script Purpose:
    This script creates a new database named 'DataWarehouseAnalytics' after checking if it already exists. 
    If the database exists, it is dropped and recreated. Additionally, this script creates a schema called gold
	
WARNING:
    Running this script will drop the entire 'DataWarehouseAnalytics' database if it exists. 
    All data in the database will be permanently deleted. Proceed with caution 
    and ensure you have proper backups before running this script.
*/

USE master;
GO

-- Drop and recreate the 'DataWarehouseAnalytics' database
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DataWarehouseAnalytics')
BEGIN
    ALTER DATABASE DataWarehouseAnalytics SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DataWarehouseAnalytics;
END;
GO

-- Create the 'DataWarehouseAnalytics' database
CREATE DATABASE DataWarehouseAnalytics;
GO

USE DataWarehouseAnalytics;
GO

-- Create Schemas

CREATE SCHEMA gold;
GO

CREATE TABLE gold.dim_customers(
	customer_key int,
	customer_id int,
	customer_number nvarchar(50),
	first_name nvarchar(50),
	last_name nvarchar(50),
	country nvarchar(50),
	marital_status nvarchar(50),
	gender nvarchar(50),
	birthdate date,
	create_date date
);
GO

CREATE TABLE gold.dim_products(
	product_key int ,
	product_id int ,
	product_number nvarchar(50) ,
	product_name nvarchar(50) ,
	category_id nvarchar(50) ,
	category nvarchar(50) ,
	subcategory nvarchar(50) ,
	maintenance nvarchar(50) ,
	cost int,
	product_line nvarchar(50),
	start_date date 
);
GO

CREATE TABLE gold.fact_sales(
	order_number nvarchar(50),
	product_key int,
	customer_key int,
	order_date date,
	shipping_date date,
	due_date date,
	sales_amount int,
	quantity tinyint,
	price int 
);
GO

TRUNCATE TABLE gold.dim_customers;
GO

BULK INSERT gold.dim_customers
FROM 'C:\projects\SQL Series\MSSQL SERVER\sql-data-analytics-project\datasets\csv-files\gold.dim_customers.csv'
WITH (
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	TABLOCK
);
GO

TRUNCATE TABLE gold.dim_products;
GO

BULK INSERT gold.dim_products
FROM 'C:\projects\SQL Series\MSSQL SERVER\sql-data-analytics-project\datasets\csv-files\gold.dim_products.csv'
WITH (
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	TABLOCK
);
GO

TRUNCATE TABLE gold.fact_sales;
GO

BULK INSERT gold.fact_sales
FROM 'C:\projects\SQL Series\MSSQL SERVER\sql-data-analytics-project\datasets\csv-files\gold.fact_sales.csv'
WITH (
	FIRSTROW = 2,
	FIELDTERMINATOR = ',',
	TABLOCK
);
GO





-- ============== Explore all the objects in Database ================== --

select * from INFORMATION_SCHEMA.TABLES;

-- ============== Explore all the columns in Database ================== --

select * from INFORMATION_SCHEMA.COLUMNS
where TABLE_NAME = 'dim_customers'

-- ============== Dimensions Exploration ================== --

-- distinct countries

select distinct country from gold.dim_customers;

-- Explore all the categories, "major division"

select distinct category from gold.dim_products;
select distinct category,subcategory from gold.dim_products;

-- ============== Date Exploration ================== --

-- Find the date of first and last order

select max(order_date) as last_orderDate ,
min(order_date) as first_orderDate,
DATEDIFF(YEAR,min(order_date),max(order_date) ) as total_timeSpan
from gold.fact_sales;

-- youngest and oldest customer

select min(birthdate) as oldest_cust, DATEDIFF(YEAR,min(birthdate),GETDATE()) as oldest_age,
max(birthdate) as youngest_cust ,DATEDIFF(YEAR,max(birthdate),GETDATE()) as youngest_age
from gold.dim_customers;

-- ============== Measures Exploration ================== --

-- Total sales
select sum(sales_amount) as total_sales from gold.fact_sales;
-- how many items sold
select sum (quantity) as items from gold.fact_sales;
-- Avg selling price
select avg (price) as avg_price from gold.fact_sales;
-- total no. of orders
select count (order_number) from gold.fact_sales;
select count (Distinct order_number) from gold.fact_sales; 
-- total no. of products
select count (product_key) from gold.dim_products;
select count (distinct product_key) from gold.dim_products;
-- total no. of customers
select count ([customer_id]) from gold.dim_customers;
-- total no. of customers who has placed the orders
select count(distinct customer_key) from gold.fact_sales;

-- Generate a Report that shows the key metrics of the business

select 'Total sales' as measure_name, sum(sales_amount) as measure_value from gold.fact_sales
union All
select 'items_quantity', sum (quantity)  from gold.fact_sales
union all 
select 'avg_price', avg (price)  from gold.fact_sales
union all
select 'total_orders', count (Distinct order_number) from gold.fact_sales
union all
select  'total no. of products', count (distinct product_key) from gold.dim_products
union all
select 'total no. of customers', count ([customer_id]) from gold.dim_customers
union all
select 'no.of_cust_placed_orders', count(distinct customer_key) from gold.fact_sales;

-- ============== Magnitude Exploration ================== --
-- comparing the measure values by categories,  >> [measures] by [dimensions]

-- no.of customers by country
select country, count ([customer_id]) as number_of_cust from gold.dim_customers
group by country order by number_of_cust desc;

-- -- no.of customers by gender
select gender, count ([customer_id]) as number_of_cust from gold.dim_customers
group by gender order by number_of_cust desc;

-- no.of products by category
select category, count ([product_id]) as number_of_prod from gold.dim_products
group by category order by number_of_prod desc;

-- avg cost by category
select category, avg ([cost]) as avg_cost from gold.dim_products
group by category order by avg_cost desc;
-- total revenue by category
select sum (sales_amount) as revenue,category from gold.fact_sales fs
left join gold.dim_products p on
fs.product_key=p.product_key
group by category order by revenue;


-- ============== Ranking Analysis ================== --

-- which top 5 products generates the highest revenue
select top 5 [product_name], 
sum (sales_amount) as revenue ,
ROW_NUMBER () over (order by sum (sales_amount) desc ) p_rank
from gold.dim_products p
left join gold.fact_sales s on
p.product_key=s.product_key
group by product_name
order by revenue desc

-- which top 10 products generates the lowest revenue
select top 10 product_name, 
sum (sales_amount) as revenue ,
ROW_NUMBER () over (order by sum (sales_amount) asc ) p_rank
from gold.fact_sales p
left join gold.dim_products s on
p.product_key=s.product_key
group by product_name
order by revenue 




-- ============== Advance Analytics Project ================== --
-- sales performance/change over time
-- Daily
select order_date,sum(sales_amount) as daily_sales from gold.fact_sales 
where order_date is not null group by order_date order by order_date ;
-- Monthly
select month(order_date)month_name,sum(sales_amount) as monthly_sales from gold.fact_sales 
where order_date is not null group by month(order_date) order by month(order_date) ;
-- Yearly
select year(order_date)year_name,sum(sales_amount) as yearly_sales from gold.fact_sales 
where order_date is not null group by year(order_date) order by year(order_date) ;

select year(order_date)year_name,sum(sales_amount) as yearly_sales, 
count([customer_key]) total_cust from gold.fact_sales 
where order_date is not null group by year(order_date) order by year(order_date) ;


-- ============== commulative Analytics ================== --
-- aggregating the data over the time, how a business is growing or declining over the time
-- Find total slaes per month and running total of sales over the time

select DATETRUNC (MONTH, order_date) as month_date,sum(sales_amount) total_sales
 from gold.fact_sales
where order_date is not null group by DATETRUNC (MONTH, order_date) order by DATETRUNC (MONTH, order_date);
-- here for running total we will use window function
select month_date, total_sales,
sum(total_sales) over (order by month_date) as running_total from(
	select DATETRUNC (MONTH, order_date) as month_date,sum(sales_amount) total_sales
	 from gold.fact_sales where order_date is not null group by DATETRUNC (MONTH, order_date) 
)t
-- partition by year
select month_date, total_sales,
sum(total_sales) over (partition by month_date order by month_date) as running_total from(
	select DATETRUNC (MONTH, order_date) as month_date,sum(sales_amount) total_sales
	 from gold.fact_sales where order_date is not null group by DATETRUNC (MONTH, order_date) 
)t

-- moving average

select month_date, total_sales,
avg(avg_total) over ( order by month_date) as moving_avg,
sum(total_sales) over ( order by month_date) as running_total from(
	select DATETRUNC (MONTH, order_date) as month_date,sum(sales_amount) total_sales,AVG(price) as avg_total
	 from gold.fact_sales where order_date is not null group by DATETRUNC (MONTH, order_date) 
)t

-- ============== Performance Analytics ================== --
-- comparing current value target value >> diff b/w target measures and current measures

/*Analyze the yearly performance of product by comparing their sales to avg sales performance of product */

select year(fs.order_date) as yearly_sales,sum(fs.sales_amount) as current_sales,ps.product_name
from gold.fact_sales fs left join gold.dim_products ps 
on fs.product_key=ps.product_key
where order_date is not null
group by year(fs.order_date) , ps.product_name;

/* so on the base of this current result we have to compare current sales with avg sales..for this purpose 
we will use CTE. */

with yearly_sales as(
	select year(fs.order_date) as order_year,sum(fs.sales_amount) as current_sales,ps.product_name
	from gold.fact_sales fs left join gold.dim_products ps 
	on fs.product_key=ps.product_key
	where order_date is not null
	group by year(fs.order_date) , ps.product_name
)
-- select * from yearly_sales; -- for checking if its working
select 
order_year,
current_sales,
avg(current_sales) over (partition by product_name) as avg_sales,
current_sales - avg(current_sales) over (partition by product_name) as diff_avg,
case 
	when current_sales - avg(current_sales) over (partition by product_name)>0 then 'Above average'
	when current_sales - avg(current_sales) over (partition by product_name)<0 then 'Below average'
	else 'average'
end as avg_change,
product_name
from yearly_sales order by product_name,order_year;

         -- ============== Part-to-Whole Analysis ================== --
-- >> analyzing how one category is imapcting/contributing the whole business
-- Find which category contributes the most by overall sales

select category,sum(sales_amount) as total_sales from gold.fact_sales fs left join gold.dim_products p
on fs.product_key=p.product_key
group by category;
-- so inorder to find the contribution of one category comparing to all the categories we will use CTE

with catg_sales as (
	select category,sum(sales_amount) as total_sales from gold.fact_sales fs left join gold.dim_products p
	on fs.product_key=p.product_key
	group by category
)
-- select * from catg_sales;
select  category,
total_sales,
sum(total_sales) over() as over_all_sales,
CONCAT (round((cast (total_sales as float)/sum(total_sales) over()) * 100 ,2) ,'%')as total_percentage
from catg_sales order by total_sales desc;


         -- ============== Data Segmentation Analysis ================== --

/*Segments products into cost ranges and count how many products falls into each category*/

select * from gold.dim_products;

select product_name, product_key,
cost,
case
		when cost < 100 then 'below 100'
		 when cost between 100 and 500 then '100 to 500 range'
		 when cost between 500 and 1000 then '500 to 1000 range'
		else 'above 1000 range'
end  cost_range
from gold.dim_products;
 -- now put all this in CTE for segmenting
 with CTE_segment as (
 select product_name, product_key,cost,
case
		when cost < 100 then 'below 100'
		 when cost between 100 and 500 then '100 to 500 range'
		 when cost between 500 and 1000 then '500 to 1000 range'
		else 'above 1000 range'
end  cost_range
from gold.dim_products
 )
-- select * from CTE_segment;
 select 
 cost_range,
 count (product_key) as total_prod_in_catg
 from CTE_segment group by cost_range;



|====================== >>>>>>>>>>> End <<<<<<<<<<<<<<<< ===============================|








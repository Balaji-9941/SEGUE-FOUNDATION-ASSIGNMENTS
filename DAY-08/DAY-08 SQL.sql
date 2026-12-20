
use classicmodels;

-- day 08 - retail inventory reservation

-- adding stock quantity to products
alter table products
add column stockQuantity int default 100;


-- task 1: reserve stock when an order is placed
-- first check whether enough stock is available.

select productCode, productName, stockQuantity
from products;


-- transaction for reserving stock
-- change the product code and quantity based on the available stock.

start transaction;

-- reduce stock only when enough stock is available
update products
set stockQuantity = stockQuantity - 5
where productCode = 'S10_1678'
and stockQuantity >= 5;

-- check whether the stock update happened
select row_count() as updated_rows;

-- insert an order
insert into orders (
    orderNumber, orderDate, requiredDate, status, customerNumber
)
values (
    50001, curdate(), date_add(curdate(), interval 7 day),
    'In Process', 103
);

-- insert the order item
insert into orderdetails (
    orderNumber, productCode, quantityOrdered, priceEach, orderLineNumber
)
select
    50001, productCode, 5, buyPrice, 1
from products
where productCode = 'S10_1678';

-- check the order
select * from orders where orderNumber = 50001;

-- save the changes if everything is correct
commit;


-- rollback example: insufficient stock
-- this product update will fail if available stock is less than 100000.

start transaction;

update products
set stockQuantity = stockQuantity - 100000
where productCode = 'S10_1678'
and stockQuantity >= 100000;

-- no stock is deducted if the condition is not satisfied.
-- rollback cancels all changes in this transaction.
rollback;


-- task 2: products having stock below their category average
-- the inner query calculates the average stock for each product line.

select productName, productLine, stockQuantity
from products p
where stockQuantity < (
    select avg(stockQuantity)
    from products
    where productLine = p.productLine
);


-- task 3: top three products by sales in each category
-- row_number gives a rank within each product category.

with product_sales as (
    select
        p.productName,
        p.productLine,
        sum(od.quantityOrdered) as total_sales
    from products p
    join orderdetails od on p.productCode = od.productCode
    group by p.productCode, p.productName, p.productLine
),
ranked_products as (
    select
        productName,
        productLine,
        total_sales,
        row_number() over (
            partition by productLine
            order by total_sales desc
        ) as product_rank
    from product_sales
)
select *
from ranked_products
where product_rank <= 3;


-- task 4: month-on-month sales using lag and lead
-- lag displays the previous month's sales.
-- lead displays the next month's sales.

with monthly_sales as (
    select
        productCode,
        date_format(o.orderDate, '%Y-%m') as sales_month,
        sum(od.quantityOrdered * od.priceEach) as total_sales
    from orders o
    join orderdetails od on o.orderNumber = od.orderNumber
    group by productCode, sales_month
)
select
    productCode,
    sales_month,
    total_sales,
    lag(total_sales) over (
        partition by productCode order by sales_month
    ) as previous_month,
    lead(total_sales) over (
        partition by productCode order by sales_month
    ) as next_month
from monthly_sales
order by productCode, sales_month;


-- task 5: understanding acid properties

-- a) atomicity
-- either stock reduction and order insertion both happen,
-- or both are cancelled using rollback.

start transaction;

update products
set stockQuantity = stockQuantity - 2
where productCode = 'S10_1678'
and stockQuantity >= 2;

-- if the order insertion fails, rollback restores the stock.
rollback;


-- b) consistency
-- stock should never become negative.
-- the condition stockQuantity >= 2 prevents an invalid deduction.

select productCode, stockQuantity
from products
where stockQuantity < 0;


-- c) isolation
-- when two customers reserve the same product,
-- transactions should not reserve the same available stock.
-- the update locks the affected row while the transaction runs.


-- d) durability
-- after commit, the stock deduction remains saved,
-- even if the database is restarted.


-- non-transactional example
-- myisam does not support transaction rollback.
-- use a test table to demonstrate the problem.

create table if not exists stock_test (
    productCode varchar(15),
    stockQuantity int
) engine = myisam;

insert into stock_test values ('TEST01', 10);

start transaction;

update stock_test
set stockQuantity = stockQuantity - 5
where productCode = 'TEST01';

rollback;

-- the deduction remains because myisam does not support rollback.
select * from stock_test;


-- innodb supports transactions, unlike myisam.
-- this is why inventory tables should use innodb.

-- day 06
-- set 1: retail sales reporting

use classicmodels;
-- task 1 and 2: eight reporting queries, using UPPER CONCAT DATEDIFF DATE_FORMAT ROUND

-- 1. top 5 products by revenue
select
    p.productName,
    round(sum(od.quantityOrdered * od.priceEach), 2) as revenue
from products p
join orderdetails od on p.productCode = od.productCode
group by p.productCode, p.productName
order by revenue desc
limit 5;

-- 2. month-wise sales
select
    date_format(o.orderDate, '%M %Y') as sales_month,
    round(sum(od.quantityOrdered * od.priceEach), 2) as total_sales
from orders o
join orderdetails od on o.orderNumber = od.orderNumber
group by year(o.orderDate), month(o.orderDate),
         date_format(o.orderDate, '%M %Y')
order by year(o.orderDate), month(o.orderDate);

-- 3. customers with more than three orders
select
    c.customerName,
    count(o.orderNumber) as total_orders
from customers c
join orders o on c.customerNumber = o.customerNumber
group by c.customerNumber, c.customerName
having count(o.orderNumber) > 3
order by total_orders desc;

-- 4. average basket value per city
select
    c.city,
    round(avg(ot.order_total), 2) as average_basket_value
from customers c
join orders o on c.customerNumber = o.customerNumber
join (
    select orderNumber,
           sum(quantityOrdered * priceEach) as order_total
    from orderdetails
    group by orderNumber
) ot on o.orderNumber = ot.orderNumber
group by c.city
order by average_basket_value desc;

-- 5. orders without recorded customer payments
select
    o.orderNumber,
    upper(c.customerName) as customer_name,
    o.orderDate,
    o.status,
    datediff(o.requiredDate, o.orderDate) as days_allowed
from orders o
join customers c on o.customerNumber = c.customerNumber
left join payments p on c.customerNumber = p.customerNumber
where p.checkNumber is null;

-- 6. customers who have not placed any orders
select
    c.customerNumber,
    concat(c.contactFirstName, ' ', c.contactLastName) as contact_name,
    c.customerName,
    c.city
from customers c
left join orders o on c.customerNumber = o.customerNumber
where o.orderNumber is null;

-- 7. product category revenue share
select
    p.productLine,
    round(sum(od.quantityOrdered * od.priceEach), 2) as category_revenue,
    round(
        sum(od.quantityOrdered * od.priceEach) * 100 /
        (select sum(quantityOrdered * priceEach) from orderdetails),
        2
    ) as revenue_percentage
from products p
join orderdetails od on p.productCode = od.productCode
group by p.productLine
order by revenue_percentage desc;

-- 8. day with the highest sales
select
    date_format(o.orderDate, '%d-%m-%Y') as sales_date,
    round(sum(od.quantityOrdered * od.priceEach), 2) as daily_sales
from orders o
join orderdetails od on o.orderNumber = od.orderNumber
group by o.orderDate
order by daily_sales desc
limit 1;

-- task 3: understanding null values
select
    count(*) as total_rows,
    count(p.amount) as payment_count,
    sum(p.amount) as total_payment,
    avg(p.amount) as average_payment
from customers c
left join payments p on c.customerNumber = p.customerNumber;

-- task 4: where and having difference
/*
where filters individual records before group by.
having filters grouped results after group by.

example:

where is used to select orders before grouping.
having is used to select customers whose order count
is greater than three.

the third query demonstrates the use of having.
*/


-- task 5: expected output notes

/*
1. top 5 products:
   displays product names and their revenue in descending order.

2. month-wise sales:
   displays each month with its total sales.

3. customers with more than three orders:
   displays customer names and their order counts.

4. average basket value per city:
   displays each city and its average order value.

5. orders without recorded customer payments:
   displays orders belonging to customers without payment records.

6. customers without orders:
   displays customer details for customers who have never ordered.

7. category revenue share:
   displays each product category, its revenue and percentage
   contribution to total revenue.

8. highest sales day:
   displays the date with the highest total sales.

null demonstration:
   displays the total joined rows, non-null payment count,
   total payment amount and average payment amount.

*/

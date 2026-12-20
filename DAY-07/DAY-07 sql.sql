use classicmodels;
-- day 07 - retail returns and refunds

-- creating a table for product returns
create table if not exists product_returns (
    return_id int auto_increment primary key,
    customerNumber int,
    productCode varchar(15),
    officeCode varchar(10),
    quantityReturned int,
    returnDate date,
    returnReason varchar(100)
);

-- creating a table for refunds
create table if not exists refunds (
    refund_id int auto_increment primary key,
    return_id int,
    customerNumber int,
    officeCode varchar(10),
    refund_amount decimal(10,2),
    refund_date date,
    returnDate date
);


-- 1. products having return rate above 10%

select
    p.productName,
    sum(od.quantityOrdered) as total_sold,
    (
        select coalesce(sum(quantityReturned), 0)
        from product_returns
        where productCode = p.productCode
    ) as returned_quantity
from products p
join orderdetails od on p.productCode = od.productCode
group by p.productCode, p.productName;


-- 2. customers who received no refund for their returns

select distinct c.customerName
from customers c
join product_returns pr
    on c.customerNumber = pr.customerNumber
where not exists (
    select 1
    from refunds r
    where r.return_id = pr.return_id
);


-- 3. stores with the highest refund amount

select
    o.city,
    sum(r.refund_amount) as total_refund
from offices o
join refunds r on o.officeCode = r.officeCode
group by o.officeCode, o.city
order by total_refund desc;


-- 4. employees and their managers

select
    e.firstName as employee,
    m.firstName as manager
from employees e
left join employees m on e.reportsTo = m.employeeNumber;


-- 5. products with the most returns

select
    p.productName,
    sum(pr.quantityReturned) as returned_quantity
from products p
join product_returns pr on p.productCode = pr.productCode
group by p.productCode, p.productName
order by returned_quantity desc;


-- 6. monthly refund details

select
    date_format(refund_date, '%M %Y') as refund_month,
    sum(refund_amount) as total_refund
from refunds
group by refund_month;


-- 7. customers with the highest refund amount

select
    c.customerName,
    sum(r.refund_amount) as total_refund
from customers c
join refunds r on c.customerNumber = r.customerNumber
group by c.customerNumber, c.customerName
order by total_refund desc;


-- 8. stores without any returns

select o.city
from offices o
left join product_returns pr on o.officeCode = pr.officeCode
where pr.return_id is null;


-- 9. count returns based on their reason

select
    returnReason,
    count(*) as total_returns
from product_returns
group by returnReason;


-- 10. average days taken to issue refunds

select
    avg(datediff(refund_date, returnDate)) as average_days
from refunds;


-- demonstrating the null problem with not in

select *
from employees
where employeeNumber not in (
    select salesRepEmployeeNumber
    from customers
);

-- not exists handles null values correctly

select *
from employees e
where not exists (
    select 1
    from customers c
    where c.salesRepEmployeeNumber = e.employeeNumber
);


-- comparing store refunds using any

select
    o.city,
    sum(r.refund_amount) as total_refund
from offices o
join refunds r on o.officeCode = r.officeCode
group by o.officeCode, o.city, o.territory
having total_refund > any (
    select sum(r2.refund_amount)
    from offices o2
    join refunds r2 on o2.officeCode = r2.officeCode
    where o2.territory = o.territory
    and o2.officeCode <> o.officeCode
    group by o2.officeCode
);


-- comparing store refunds using all

select
    o.city,
    sum(r.refund_amount) as total_refund
from offices o
join refunds r on o.officeCode = r.officeCode
group by o.officeCode, o.city, o.territory
having total_refund > all (
    select sum(r2.refund_amount)
    from offices o2
    join refunds r2 on o2.officeCode = r2.officeCode
    where o2.territory = o.territory
    and o2.officeCode <> o.officeCode
    group by o2.officeCode
);


-- nested subquery 1
-- products having returns above the average return quantity

select productName
from products
where productCode in (
    select productCode
    from product_returns
    group by productCode
    having sum(quantityReturned) > (
        select avg(quantityReturned)
        from product_returns
    )
);


-- nested subquery 2
-- customers whose refund amount is above the average refund

select customerName
from customers
where customerNumber in (
    select customerNumber
    from refunds
    group by customerNumber
    having sum(refund_amount) > (
        select avg(refund_amount)
        from refunds
    )
);


-- performance notes if data grows 100 times

-- 1. return rate: use indexes on productCode.
-- 2. customers without refunds: index customerNumber and return_id.
-- 3. store refunds: index officeCode.
-- 4. employee managers: index reportsTo.
-- 5. returned products: index productCode.
-- 6. monthly refunds: index refund_date.
-- 7. customer refunds: index customerNumber.
-- 8. stores without returns: index officeCode.
-- 9. return reasons: index returnReason.
-- 10. refund days: index refund_date and returnDate.
--
-- indexes help searches become faster when records increase.
-- explain can be used to check query performance.

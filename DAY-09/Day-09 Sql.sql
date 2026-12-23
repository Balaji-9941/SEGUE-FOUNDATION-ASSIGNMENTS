
-- Day 9 Assessment
-- set 1: Retail order fulfilment


-- 1. views

create or replace view vw_order_summary as
select
    o.order_id,
    o.customer_id,
    o.order_date,
    o.status,
    oi.product_id,
    oi.quantity,
    oi.unit_price
from orders o
join order_items oi
on o.order_id = oi.order_id;



create or replace view vw_low_stock as
select
    product_id,
    product_name,
    stock_qty
from products
where stock_qty <= 10
with check option;



update vw_low_stock
set stock_qty = 5
where product_id = 1;


-- 2. stored procedure to place an order

delimiter //

create procedure sp_place_order(
    in p_customer_id int,
    in p_product_id int,
    in p_quantity int,
    out p_order_no int
)
begin
    declare v_stock int;
    declare v_price decimal(10,2);

    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    select stock_qty, selling_price
    into v_stock, v_price
    from products
    where product_id = p_product_id
    for update;

    if v_stock is null or v_stock < p_quantity or p_quantity <= 0 then
        signal sqlstate '45000'
        set message_text = 'insufficient stock or invalid quantity';
    end if;

    insert into orders(customer_id, order_date, status)
    values(p_customer_id, now(), 'pending');

    set p_order_no = last_insert_id();

    insert into order_items(order_id, product_id, quantity, unit_price)
    values(p_order_no, p_product_id, p_quantity, v_price);

    update products
    set stock_qty = stock_qty - p_quantity
    where product_id = p_product_id;

    commit;
end //

delimiter ;


set @order_no = 0;

call sp_place_order(101, 1, 2, @order_no);

select @order_no as order_number;


-- 3. stored function to calculate order total with tax

delimiter //

create function fn_order_total_with_tax(p_order_id int)
returns decimal(10,2)
deterministic
reads sql data
begin
    declare v_total decimal(10,2);

    select ifnull(sum(quantity * unit_price), 0)
    into v_total
    from order_items
    where order_id = p_order_id;

    -- adding 18 percent tax
    return v_total + (v_total * 0.18);
end //

delimiter ;



select
    order_id,
    fn_order_total_with_tax(order_id) as total_with_tax
from orders;


-- functions and procedures comparison

-- function:
-- 1. must return a value.
-- 2. can be used inside select statements.
-- 3. mainly used for calculations.

-- procedure:
-- 1. may return values using out parameters.
-- 2. called using the call statement.
-- 3. used for performing multiple operations.


-- 4. cursor-based procedure


create table if not exists follow_ups (
    follow_up_id int primary key auto_increment,
    order_id int,
    follow_up_date date,
    note varchar(255)
);


delimiter //

create procedure sp_pending_order_followup()
begin
    declare v_order_id int;
    declare done int default 0;

    declare order_cursor cursor for
        select order_id
        from orders
        where status = 'pending'
        and order_date < now() - interval 3 day;

    declare continue handler for not found
    set done = 1;

    open order_cursor;

    read_loop: loop
        fetch order_cursor into v_order_id;

        if done = 1 then
            leave read_loop;
        end if;

        -- insert follow-up for each pending order
        insert into follow_ups(order_id, follow_up_date, note)
        values(v_order_id, curdate(), 'order pending for more than 3 days');

    end loop;

    close order_cursor;
end //

delimiter ;


-- execute cursor procedure

call sp_pending_order_followup();


-- 5. cursor versus set-based approach


insert into follow_ups(order_id, follow_up_date, note)
select
    order_id,
    curdate(),
    'order pending for more than 3 days'
from orders
where status = 'pending'
and order_date < now() - interval 3 day
and not exists (
    select 1
    from follow_ups f
    where f.order_id = orders.order_id
);


-- cursor vs set-based comparison

-- cursor:
-- processes records one by one.
-- useful when each record needs separate processing.
-- generally slower for large amounts of data.

-- set-based:
-- processes multiple records in one statement.
-- generally faster and simpler.
-- preferred for bulk database operations.


-- ==========================================
-- 6. raising a business error using signal
-- ==========================================

delimiter //

create procedure sp_check_stock(in p_product_id int)
begin
    declare v_stock int;

    select stock_qty
    into v_stock
    from products
    where product_id = p_product_id;

    if v_stock < 1 then
        signal sqlstate '45000'
        set message_text = 'product is out of stock';
    end if;

    select 'product is available' as message;
end //

delimiter ;


-- calling the procedure

call sp_check_stock(1);



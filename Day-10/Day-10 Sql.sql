
-- Day 10 Assessment
-- Set 1: Retail price change audit



-- 1. create price audit table

create table if not exists price_audit (
    audit_id int primary key auto_increment,
    product_id int,
    old_price decimal(10,2),
    new_price decimal(10,2),
    changed_by varchar(100),
    changed_at datetime
);


-- 2. after update trigger

delimiter //

create trigger trg_after_price_update
after update on product_price
for each row
begin
    if old.selling_price <> new.selling_price then
        insert into price_audit(
            product_id,
            old_price,
            new_price,
            changed_by,
            changed_at
        )
        values(
            new.product_id,
            old.selling_price,
            new.selling_price,
            user(),
            now()
        );
    end if;
end //

delimiter ;

-- 3. before update trigger

delimiter //

create trigger trg_before_price_update
before update on product_price
for each row
begin
    if new.selling_price < new.cost_price then
        signal sqlstate '45000'
        set message_text = 'selling price cannot be below cost price';
    end if;
end //

delimiter ;

-- 4. testing single-row update

select product_id, cost_price, selling_price
from product_price
where product_id = 1;

update product_price
set selling_price = selling_price + 50
where product_id = 1;


select *
from price_audit
where product_id = 1;

-- 5. testing multi-row update


update product_price
set selling_price = selling_price + 20
where product_id in (1, 2, 3);

select *
from price_audit
order by audit_id desc;

-- 6. testing invalid price update

update product_price
set selling_price = cost_price - 10
where product_id = 1;

-- 7. verify triggers using information_schema

select
    trigger_name,
    event_manipulation,
    event_object_table,
    action_timing,
    action_statement
from information_schema.triggers
where trigger_schema = database();

-- 8. trigger execution evidence

select
    audit_id,
    product_id,
    old_price,
    new_price,
    changed_by,
    changed_at
from price_audit
order by audit_id;

-- 9. trigger explanation and pitfalls

-- mysql triggers are row-level triggers.
-- for each row means the trigger executes once
-- for every affected row.

-- single-row update:
-- trigger executes once and creates one audit record.

-- multi-row update:
-- trigger executes separately for every affected row.
-- for example, updating 3 products creates 3 audit records.


-- two risks of using triggers:

-- 1. hidden logic:
-- trigger logic runs automatically in the background.
-- developers may not know why a database value changed.

-- 2. cascading effects:
-- one trigger may modify another table and activate
-- additional triggers, making debugging difficult.


-- when application code is better:

-- when a price change requires complex business logic,
-- user approval, notifications or external api calls,
-- application code is easier to maintain and manage.

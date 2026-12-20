-- Set 2: Bank branch accounts


-- Task 1: Normalisation

/*
The original sheet contains customer, address, account number,
account type, branch, relationship manager and balance.

To avoid storing repeated information, the data is divided
into six tables:

1. customers - stores customer details.
2. branches - stores branch information.
3. relationship_managers - stores manager details.
4. account_types - stores different account types.
5. accounts - stores account number, balance, branch,
   account type, manager and opening date.
6. account_holders - connects customers with their accounts.

3NF Justification:

1NF: all columns contain single values and there are no
repeating groups.

2NF: non-key attributes depend on the complete primary key.
the account_holders table uses a composite key and has
no additional non-key attributes.

3NF: customer, branch, manager and account type details
are maintained separately, avoiding transitive dependencies.

Candidate keys:

customers - customer_id, email, phone
branches - branch_id, branch_code
relationship_managers - manager_id, employee_code
account_types - account_type_id, type_name
accounts - account_id, account_number
account_holders - (account_id, customer_id)

composite key:

account_holders uses (account_id, customer_id) as its
composite primary key. this avoids adding the same customer
to the same account more than once.

account_number is also a candidate key because it is unique.
*/


-- Task 2: Database and table creation

create database bank_branch_db;
use bank_branch_db;


create table customers (
    customer_id int auto_increment primary key,
    customer_name varchar(100) not null,
    email varchar(100) not null unique,
    phone char(10) not null unique,
    address varchar(255) not null,
    city varchar(60) not null,
    state varchar(60) not null,
    pincode char(6) not null
);

/*
int is used for the automatically generated customer id.
varchar is suitable for names, emails and addresses because
their lengths can vary. char is used for phone and pincode
because they have fixed lengths. email and phone are unique.
*/


create table branches (
    branch_id int auto_increment primary key,
    branch_code varchar(15) not null unique,
    branch_name varchar(100) not null,
    address varchar(255) not null,
    city varchar(60) not null,
    state varchar(60) not null,
    pincode char(6) not null
);

/*
int is used for the branch id, while varchar stores the
branch name, code and address. char(6) is used for pincode.
*/


create table relationship_managers (
    manager_id int auto_increment primary key,
    employee_code varchar(20) not null unique,
    manager_name varchar(100) not null,
    email varchar(100) not null unique,
    phone char(10) not null unique,
    branch_id int not null,
    constraint fk_manager_branch
        foreign key (branch_id) references branches(branch_id)
);


create table account_types (
    account_type_id int auto_increment primary key,
    type_name varchar(30) not null unique,
    description varchar(255),
    constraint chk_account_type
        check (type_name in
        ('savings', 'current', 'fixed_deposit', 'recurring_deposit'))
);

/*
The check constraint allows only the four account types
mentioned above. varchar is used because the type names
have different lengths.
*/


create table accounts (
    account_id int auto_increment primary key,
    account_number varchar(20) not null unique,
    account_type_id int not null,
    branch_id int not null,
    manager_id int not null,
    balance decimal(15,2) not null default 0.00,
    opening_date date not null,

    constraint fk_account_type
        foreign key (account_type_id)
        references account_types(account_type_id),

    constraint fk_account_branch
        foreign key (branch_id)
        references branches(branch_id),

    constraint fk_account_manager
        foreign key (manager_id)
        references relationship_managers(manager_id),

    constraint chk_account_balance
        check (balance >= 0)
);

/*
int is used for ids and foreign keys.
varchar(20) is used for account numbers because they may
contain leading zeros.

decimal(15,2) is used for balance to store money accurately.
float and double are avoided because they can store
approximate values.

date stores the account opening date.
the check constraint prevents negative balances.
the unique constraint avoids duplicate account numbers.
*/


create table account_holders (
    account_id int not null,
    customer_id int not null,
    holder_type varchar(20) not null default 'primary',

    primary key (account_id, customer_id),

    constraint fk_holder_account
        foreign key (account_id) references accounts(account_id),

    constraint fk_holder_customer
        foreign key (customer_id) references customers(customer_id),

    constraint chk_holder_type
        check (holder_type in ('primary', 'joint'))
);

/*
account_id and customer_id together form the composite key.
this table also supports joint accounts, where more than
one customer can share the same account.
*/


/*
er diagram relationships:

branches 1 ----- many relationship_managers
branches 1 ----- many accounts
relationship_managers 1 ----- many accounts
account_types 1 ----- many accounts
accounts 1 ----- many account_holders
customers 1 ----- many account_holders

customers and accounts have a many-to-many relationship
through the account_holders table.
*/


-- Task 3: drop, truncate and delete


-- creating a table for testing

create table testtable (
    id int auto_increment primary key,
    name varchar(50) not null
);


-- inserting sample records

insert into testtable (name)
values ('arun'), ('bala'), ('charan');


-- delete example

delete from testtable;
select * from testtable;

/*
effect: all records are deleted, but the table remains.
the auto_increment value is not reset, so the next id is 4.
*/

-- checking auto_increment after delete

insert into testtable (name) values ('deepak');
select * from testtable;

/*
effect: deepak gets id 4, showing that delete does not
reset the auto_increment counter.
*/

-- checking rollback with delete

start transaction;
delete from testtable;
select * from testtable;
rollback;
select * from testtable;

/*
effect: the deleted record comes back after rollback.
this works because delete is a dml operation and the
table uses the innodb storage engine.
*/

-- truncate example

truncate table testtable;
select * from testtable;

/*
effect: all records are removed, but the table structure
remains. the auto_increment counter is reset.
truncate is a ddl operation and cannot be rolled back
using rollback in mysql.
*/

-- checking auto_increment after truncate

insert into testtable (name) values ('elan');
select * from testtable;

/*
effect: elan gets id 1, confirming that truncate
resets the auto_increment counter.
*/

-- drop example

drop table testtable;

/*
effect: both the records and table structure are removed.
the table no longer exists. drop is a ddl operation and
cannot be rolled back using rollback in mysql.
*/


-- Task 4: insert, update, delete and operators

/*
Adding a few basic records first so that the following
queries can be tested without depending on old data.
*/

insert into branches
(branch_code, branch_name, address, city, state, pincode)
values
('br001', 't nagar branch', 'north usman road',
 'chennai', 'tamil nadu', '600017');

insert into relationship_managers
(employee_code, manager_name, email, phone, branch_id)
values
('emp001', 'ramesh kumar', 'ramesh@bank.com',
 '9876543210', 1);

insert into account_types (type_name, description)
values ('savings', 'regular savings account');

insert into customers
(customer_name, email, phone, address, city, state, pincode)
values
('arun', 'arun@gmail.com', '9000000001',
 'anna nagar', 'chennai', 'tamil nadu', '600040');


-- adding kyc_status before inserting task 4 records

alter table customers
add column kyc_status varchar(20) not null default 'pending';


-- inserting an existing account for testing

insert into accounts
(account_number, account_type_id, branch_id, manager_id, balance, opening_date)
values
('acc100001', 1, 1, 1, 25000.00, '2026-07-05');

insert into account_holders (account_id, customer_id)
values (1, 1);


/*
The basic records are now available for testing.
arun has one savings account with a balance of 25000.
*/


-- 1. insert records

insert into customers
(customer_name, email, phone, address, city, state, pincode)
values
('naveen', 'naveen@gmail.com', '9000000009',
 'chromepet', 'chennai', 'tamil nadu', '600044');

insert into accounts
(account_number, account_type_id, branch_id, manager_id, balance, opening_date)
values
('acc100013', 1, 1, 1, 55000.00, '2026-09-20');


-- 2. update records
update customers
set kyc_status = 'verified'
where customer_id = @customer_id;

/*
effect: naveen's kyc status is changed from pending
to verified.
*/

update accounts
set balance = 65000.00
where account_id = @account_id;

/*
effect: the new account balance is updated from 55000
to 65000.
*/


-- 3. delete records
delete from account_holders
where account_id = @account_id
and customer_id = @customer_id;

delete from accounts
where account_id = @account_id;

/*
effect: the account holder relationship is removed first,
followed by the account. naveen's customer record remains.
*/


-- 4. and operator
select *
from accounts
where opening_date >= '2026-07-01'
and opening_date < '2026-10-01'
and balance > 20000;

/*
effect: displays accounts opened during q3 2026
with a balance above 20000. all conditions must match.
*/


-- 5. or operator
select a.account_number, at.type_name, a.balance
from accounts a
join account_types at
on a.account_type_id = at.account_type_id
where at.type_name = 'savings'
or at.type_name = 'current';

/*
effect: displays savings and current accounts.
either one of the conditions can be true.
*/


-- 6. in operator
select account_number, branch_id, balance
from accounts
where branch_id in (1, 2, 3);

/*
effect: displays accounts belonging to branches 1, 2 or 3.
*/


-- 7. between operator
select account_number, balance
from accounts
where balance between 20000 and 100000;

/*
effect: displays accounts with balances between 20000
and 100000. both limit values are included.
*/


-- 8. like operator
select *
from customers
where customer_name like 'a%';

/*
effect: displays customers whose names start with a.
the % symbol matches any number of following characters.
*/


-- task 5: alter table operations


-- adding a new column
alter table customers
add column kyc_status_note varchar(50) default 'not updated';

/*
effect: a new column is added to store additional
information about the customer's kyc status.
existing records receive the default value.
*/


-- renaming the relationship managers table
rename table relationship_managers to branch_managers;

/*
effect: the table is renamed to branch_managers.
the existing records and foreign key relationship
are retained.
*/


-- dropping a constraint
alter table account_types
drop check chk_account_type;

/*
effect: the check constraint is removed.
the table can now accept account type values outside
the four values previously allowed.
other constraints remain unchanged.
*/
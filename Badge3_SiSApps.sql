create database SMOOTHIES comment = "Badge 3";

create or replace table SMOOTHIES.PUBLIC.FRUIT_OPTIONS(
FRUIT_ID number,
FRUIT_NAME varchar(25)
);

create file format smoothies.public.two_headerrow_pct_delim
   type = CSV,
   skip_header = 2,    -- There are two header rows. 
   field_delimiter = '%',
   trim_space = TRUE
;

SELECT $2 as FRUIT_ID, $1 as FRUIT_NAME
FROM @SMOOTHIES.PUBLIC.MY_UPLOADED_FILES/fruits_available_for_smoothies.txt
(FILE_FORMAT => SMOOTHIES.PUBLIC.TWO_HEADERROW_PCT_DELIM);


COPY INTO smoothies.public.fruit_options
from ( SELECT $2 as FRUIT_ID, $1 as FRUIT_NAME
from @smoothies.public.my_uploaded_files/fruits_available_for_smoothies.txt )
file_format = (format_name = smoothies.public.two_headerrow_pct_delim)
on_error = abort_statement
purge = true;  -- delete the file once loaded.


create or replace table SMOOTHIES.PUBLIC.ORDERS
(
ingredients varchar(200)
);

insert into smoothies.public.orders(ingredients) values ('Dragon Fruit Blueberries ');

select * from smoothies.public.orders;

truncate table smoothies.public.orders;

alter table smoothies.public.orders add column name_on_order varchar(100);

insert into smoothies.public.orders(ingredients, name_on_order) values ('Blueberries Elderberries Honeydew Dragon Fruit Cantaloupe ','Ellie smoothie');

alter table smoothies.public.orders add column ORDER_FILLED BOOLEAN DEFAULT FALSE;

update smoothies.public.orders
set order_filled = true
where name_on_order is null;

// 🥋 Create a Sequence to Use as a Row ID
create sequence smoothies.public.order_seq
    start = 1
    increment = 2
    ORDER
    comment = 'Provide a unique id for each smoothie order';

alter table smoothies.public.orders 
add column ORDER_UID integer 
default smoothies.public.order_seq.nextval
constraint ORDER_UID unique enforced;

-- make sure everyone has the same table
create or replace table smoothies.public.orders (
       order_uid integer default smoothies.public.order_seq.nextval,
       order_filled boolean default false,
       name_on_order varchar(100),
       ingredients varchar(200),
       constraint order_uid unique (order_uid),
       order_ts timestamp_ltz default current_timestamp()
);


create function sum_mystery_bag_vars(var1 number, var2 number, var3 number)
returns number as 'select var1+var2+var3';

select sum_mystery_bag_vars(12,36,204);

// We need the dollar sign symbol when referring to local variables. 

set eeny = 4; -- Local variable being set. 
set meeny = 67.2;
set miney_mo = -39;

select sum_mystery_bag_vars($eeny, $meeny, $miney_mo);

create function NEUTRALIZE_WHINING(Whinng text)
returns text as 'select INITCAP(Whinng)';

set aWhining = 'day dAy uP';
select NEUTRALIZE_WHINING($aWhining);

// Lesson 10: Using API Data With Variables  🥋 Updating the multiselect

select * from orders;

select * from fruit_options where fruit_name = 'Jack Fruit';
select * from fruit_options;

alter table fruit_options add column search_on VARCHAR(25);

update fruit_options
set search_on = fruit_name;


update fruit_options
set search_on = 'Jackfruit'
where fruit_name = 'Jack Fruit';



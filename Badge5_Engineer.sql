create database AGS_GAME_AUDIENCE comment = "Badge 5";
drop schema PUBLIC;
create schema RAW;
create schema ENHANCED;
create table GAME_LOGS(RAW_LOG VARIANT);
SHOW STAGES IN SCHEMA ags_game_audience.raw;
list @uni_kishore/kickoff;
list @uni_kishore/;
create file format AGS_GAME_AUDIENCE.RAW.FF_JSON_LOGS type = JSON strip_outer_array = true;
select
    $1 -- 250 rows
from
    @uni_kishore/kickoff (file_format => FF_JSON_LOGS);
select
    $1 -- 284 rows
from
    @uni_kishore/updated_feed (file_format => FF_JSON_LOGS);
copy into ags_game_audience.raw.game_logs
from
    @uni_kishore/updated_feed file_format = (format_name = FF_JSON_LOGS);
select
    *
from
    game_logs;
create
    or replace view LOGS as
SELECT
    RAW_LOG:ip_address::text AS IP_ADDRESS,
    RAW_LOG:user_event::text AS USER_EVENT,
    RAW_LOG:datetime_iso8601::datetime AS datetime_iso8601,
    RAW_LOG:user_login::text as USER_LOGIN,
    *
FROM
    game_logs -- where USER_LOGIN like '%prajina%';
where
    RAW_LOG:agent::text is null
order by
    4;
select
    *
from
    LOGS;
select
    parse_ip('100.41.16.160', 'inet');
select
    parse_ip('107.217.231.17', 'inet'):host,
    parse_ip('107.217.231.17', 'inet'):family;
select
    current_timestamp();
alter session
set
    timezone = 'UTC';
alter session
set
    timezone = 'Africa/Nairobi';
select
    start_ip,
    end_ip,
    start_ip_int,
    end_ip_int,
    city,
    region,
    country,
    timezone
from
    IPINFO_GEOLOC.demo.location
where
    parse_ip('100.41.16.160', 'inet'):ipv4 --Kishore's Headset's IP Address
    BETWEEN start_ip_int
    AND end_ip_int;
select
    logs.*,
    loc.city,
    loc.region,
    loc.country,
    loc.timezone
from
    AGS_GAME_AUDIENCE.RAW.LOGS logs
    join IPINFO_GEOLOC.demo.location loc
where
    parse_ip(logs.ip_address, 'inet'):ipv4 BETWEEN start_ip_int
    AND end_ip_int;
create table ags_game_audience.enhanced.LOGS_ENHANCED_BU clone ags_game_audience.enhanced.LOGS_ENHANCED;
    -- create table ags_game_audience.enhanced.logs_enhanced as(
SELECT
    logs.ip_address,
    logs.user_login as GAMER_NAME,
    logs.user_event as GAME_EVENT_NAME,
    logs.datetime_iso8601 as GAME_EVENT_UTC,
    city,
    region,
    country,
    timezone as GAMER_LTZ_NAME,
    convert_timezone('UTC', timezone, logs.datetime_iso8601) as game_event_ltz,
    dayname(game_event_ltz) as DOW_NAME,
    lu.tod_name
from
    AGS_GAME_AUDIENCE.RAW.LOGS logs
    JOIN IPINFO_GEOLOC.demo.location loc ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
    AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) BETWEEN start_ip_int AND end_ip_int
    join ags_game_audience.raw.time_of_day_lu lu on date_part(hour, game_event_ltz) = lu.hour;
select
    *
from
    ENHANCED.LOGS_ENHANCED;
    --a Look Up table to convert from hour number to "time of day name"
    create table ags_game_audience.raw.time_of_day_lu (hour number, tod_name varchar(25));
    --insert statement to add all 24 rows to the table
insert into
    time_of_day_lu
values
    (6, 'Early morning'),
    (7, 'Early morning'),
    (8, 'Early morning'),
    (9, 'Mid-morning'),
    (10, 'Mid-morning'),
    (11, 'Late morning'),
    (12, 'Late morning'),
    (13, 'Early afternoon'),
    (14, 'Early afternoon'),
    (15, 'Mid-afternoon'),
    (16, 'Mid-afternoon'),
    (17, 'Late afternoon'),
    (18, 'Late afternoon'),
    (19, 'Early evening'),
    (20, 'Early evening'),
    (21, 'Late evening'),
    (22, 'Late evening'),
    (23, 'Late evening'),
    (0, 'Late at night'),
    (1, 'Late at night'),
    (2, 'Late at night'),
    (3, 'Toward morning'),
    (4, 'Toward morning'),
    (5, 'Toward morning');
select
    tod_name,
    listagg(hour, ',')
from
    time_of_day_lu
group by
    tod_name;
MERGE INTO ENHANCED.LOGS_ENHANCED e USING RAW.LOGS r ON r.user_login = e.GAMER_NAME
    WHEN MATCHED THEN
UPDATE
SET
    IP_ADDRESS = 'Hey I updated matching rows!';
MERGE INTO ENHANCED.LOGS_ENHANCED e USING (
        SELECT
            logs.ip_address,
            logs.user_login as GAMER_NAME,
            logs.user_event as GAME_EVENT_NAME,
            logs.datetime_iso8601 as GAME_EVENT_UTC,
            city,
            region,
            country,
            timezone as GAMER_LTZ_NAME,
            convert_timezone('UTC', timezone, logs.datetime_iso8601) as game_event_ltz,
            dayname(game_event_ltz) as DOW_NAME,
            lu.tod_name
        from
            AGS_GAME_AUDIENCE.RAW.LOGS logs
            JOIN IPINFO_GEOLOC.demo.location loc ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
            AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) BETWEEN start_ip_int
            AND end_ip_int
            join ags_game_audience.raw.time_of_day_lu lu on date_part(hour, game_event_ltz) = lu.hour
    ) r ON r.GAMER_NAME = e.GAMER_NAME
    and r.GAME_EVENT_NAME = e.GAME_EVENT_NAME
    and r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
    WHEN NOT MATCHED THEN
insert
    (
        ip_address,
        GAMER_NAME,
        GAME_EVENT_NAME,
        GAME_EVENT_UTC,
        city,
        region,
        country,
        Gamer_LTZ_Name,
        Game_Event_LTZ,
        DOW_Name,
        TOD_Name
    )
values
    (
        ip_address,
        GAMER_NAME,
        GAME_EVENT_NAME,
        GAME_EVENT_UTC,
        city,
        region,
        country,
        Gamer_LTZ_Name,
        Game_Event_LTZ,
        DOW_Name,
        TOD_Name
    );
use role accountadmin;
--You have to run this grant or you won't be able to test your tasks while in SYSADMIN role
    --this is true even if SYSADMIN owns the task!!
    grant execute task on account to role SYSADMIN;
use role sysadmin;
    --Now you should be able to run the task, even if your role is set to SYSADMIN
    execute task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;
    --the SHOW command might come in handy to look at the task
    show tasks in account;
    --you can also look at any task more in depth using DESCRIBE
    describe task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;
    -- We can manually run the task any time, using:
    EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;
create
    or replace task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED warehouse = COMPUTE_WH schedule = '5 minutes' as MERGE INTO ENHANCED.LOGS_ENHANCED e USING (
        SELECT
            logs.ip_address,
            logs.user_login as GAMER_NAME,
            logs.user_event as GAME_EVENT_NAME,
            logs.datetime_iso8601 as GAME_EVENT_UTC,
            city,
            region,
            country,
            timezone as GAMER_LTZ_NAME,
            convert_timezone('UTC', timezone, logs.datetime_iso8601) as game_event_ltz,
            dayname(game_event_ltz) as DOW_NAME,
            lu.tod_name
        from
            AGS_GAME_AUDIENCE.RAW.LOGS logs
            JOIN IPINFO_GEOLOC.demo.location loc ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
            AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) BETWEEN start_ip_int
            AND end_ip_int
            join ags_game_audience.raw.time_of_day_lu lu on date_part(hour, game_event_ltz) = lu.hour
    ) r ON r.GAMER_NAME = e.GAMER_NAME
    and r.GAME_EVENT_NAME = e.GAME_EVENT_NAME
    and r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
    WHEN NOT MATCHED THEN
insert
    (
        ip_address,
        GAMER_NAME,
        GAME_EVENT_NAME,
        GAME_EVENT_UTC,
        city,
        region,
        country,
        Gamer_LTZ_Name,
        Game_Event_LTZ,
        DOW_Name,
        TOD_Name
    )
values
    (
        ip_address,
        GAMER_NAME,
        GAME_EVENT_NAME,
        GAME_EVENT_UTC,
        city,
        region,
        country,
        Gamer_LTZ_Name,
        Game_Event_LTZ,
        DOW_Name,
        TOD_Name
    );
    --Testing cycle for MERGE. Use these commands to make sure the Merge works as expected
    --Write down the number of records in your table
select
    *
from
    AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;
    --94
    --Run the Merge a few times. No new rows should be added at this time
    EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;
    --Check to see if your row count changed
select
    *
from
    AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;
    --94
    --Insert a test record into your Raw Table
    --You can change the user_event field each time to create "new" records
    --editing the ip_address or datetime_iso8601 can complicate things more than they need to
    --editing the user_login will make it harder to remove the fake records after you finish testing
INSERT INTO
    ags_game_audience.raw.game_logs
select
    PARSE_JSON(
        '{"datetime_iso8601":"2025-01-01 00:00:00.000", "ip_address":"196.197.196.255", "user_event":"fake event", "user_login":"fake user"}'
    );
    --After inserting a new row, run the Merge again
    EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;
    --Check to see if any rows were added
select
    *
from
    AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;
    -- 95 now
    --When you are confident your merge is working, you can delete the raw records
delete from
    ags_game_audience.raw.game_logs
where
    raw_log like '%fake user%';
    --You should also delete the fake rows from the enhanced table
delete from
    AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED
where
    gamer_name = 'fake user';
    --Row count should be back to what it was in the beginning

select
    *
from
    AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

    
SELECT
    CURRENT_TIMESTAMP();
    
SHOW PARAMETERS LIKE '%timezone%';

alter session
set
    timezone = 'UTC';


create or replace TABLE AGS_GAME_AUDIENCE.RAW.PL_GAME_LOGS (
	RAW_LOG VARIANT
);

COPY INTO AGS_GAME_AUDIENCE.RAW.PL_GAME_LOGS
from @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
file_format = (format_name = ff_json_logs);

-- step 1, how many file are there?
list @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE;
-- step 2, the task load files to PL_GAME_LOGS
EXECUTE TASK AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES;
-- total rows in table should be 10 * total files of step 1.
select count(*) from PL_GAME_LOGS;


-- this is TASK 1
create or replace TASK AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES
    schedule='10 MINUTE'
	-- warehouse=COMPUTE_WH
	USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
	as 
COPY INTO AGS_GAME_AUDIENCE.RAW.PL_GAME_LOGS
from @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
file_format = (format_name = AGS_GAME_AUDIENCE.RAW.ff_json_logs);

   

-- create or replace view AGS_GAME_AUDIENCE.RAW.PL_LOGS(
	IP_ADDRESS,
	USER_EVENT,
	DATETIME_ISO8601,
	USER_LOGIN,
	RAW_LOG
) as 
SELECT
  RAW_LOG:ip_address::text AS IP_ADDRESS,
  RAW_LOG:user_event::text AS USER_EVENT,
  RAW_LOG:datetime_iso8601::datetime AS datetime_iso8601,
  RAW_LOG:user_login::text as USER_LOGIN,
  *
FROM PL_GAME_LOGS;

select * from PL_LOGS;

-- this is TASK2 ---------------------------------------------------
create or replace task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED
	schedule='10 MINUTE'
    -- warehouse=COMPUTE_WH
	USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    -- after AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES
	as 
MERGE INTO ENHANCED.LOGS_ENHANCED e
USING (
    SELECT 
      logs.ip_address
    , logs.user_login as GAMER_NAME
    , logs.user_event as GAME_EVENT_NAME
    , logs.datetime_iso8601 as GAME_EVENT_UTC
    , city
    , region
    , country
    , timezone as GAMER_LTZ_NAME
    , convert_timezone('UTC',timezone,logs.datetime_iso8601) as game_event_ltz
    , dayname(game_event_ltz) as DOW_NAME
    , lu.tod_name
    from AGS_GAME_AUDIENCE.RAW.ED_PIPELINE_LOGS logs
    JOIN IPINFO_GEOLOC.demo.location loc 
    ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
    AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
    BETWEEN start_ip_int AND end_ip_int
    join ags_game_audience.raw.time_of_day_lu lu on 
        date_part(hour,game_event_ltz) = lu.hour
) r
ON      r.GAMER_NAME = e.GAMER_NAME
    and r.GAME_EVENT_NAME = e.GAME_EVENT_NAME
    and r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
WHEN NOT MATCHED THEN
    insert (ip_address, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, city, region, country, Gamer_LTZ_Name, Game_Event_LTZ, DOW_Name, TOD_Name) 
    values (ip_address, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, city, region, country, Gamer_LTZ_Name, Game_Event_LTZ, DOW_Name, TOD_Name);


TRUNCATE table ENHANCED.LOGS_ENHANCED;
select count(*) from ENHANCED.LOGS_ENHANCED;

// Check task history
-- It does not promise immediate visibility after a task finishes. I'm still missing line of Dec 25, 2025, 12:11:40 AM 
SELECT *
FROM TABLE(
    AGS_GAME_AUDIENCE.INFORMATION_SCHEMA.TASK_HISTORY(
        TASK_NAME => 'LOAD_LOGS_ENHANCED',
        SCHEDULED_TIME_RANGE_START => DATEADD('minute', -30, CURRENT_TIMESTAMP())
    )
)
ORDER BY QUERY_START_TIME DESC;


-- resume and suspend taska 
alter task AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES resume;
alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED resume; 

alter task AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES suspend;
alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED suspend;

EXECUTE TASK AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES; 
EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED; 
-- will get Execute task cannot be called on non-root task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED.
-- because this task is now after AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES
// how to do like start sql agent job at step n like in sql server, 
ALTER TASK child_task REMOVE AFTER;
EXECUTE TASK child_task;
ALTER TASK child_task ADD AFTER parent_task;

// Checking Tallies Along the Way
--Step 1 - how many files in the bucket?
list @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE;

--Step 2 - number of rows in raw table (should be file count x 10)
select count(*) from AGS_GAME_AUDIENCE.RAW.PL_GAME_LOGS;

--Step 3 - number of rows in raw view (should be file count x 10)
select count(*) from AGS_GAME_AUDIENCE.RAW.PL_LOGS;

--Step 4 - number of rows in enhanced table (should be file count x 10 but fewer rows is okay because not all IP addresses are available from the IPInfo share)
select count(*) from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

//Serverless compute is more efficient for frequent small tasks.
-- Grant Serverless Task Management to SYSADMIN
use role accountadmin;
grant EXECUTE MANAGED TASK on account to SYSADMIN;

--switch back to sysadmin
use role sysadmin;

// A New Select with Metadata and Pre-Load JSON Parsing 
create table ED_PIPELINE_LOGS as -- ED stands for "Event-Driven" 
 SELECT 
    METADATA$FILENAME as log_file_name --new metadata column
  , METADATA$FILE_ROW_NUMBER as log_file_row_id --new metadata column
  , current_timestamp(0) as load_ltz --new local time of load
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
  (file_format => 'ff_json_logs');


create or replace TABLE AGS_GAME_AUDIENCE.RAW.ED_PIPELINE_LOGS (
	LOG_FILE_NAME VARCHAR(100),
	LOG_FILE_ROW_ID NUMBER(18,0),
	LOAD_LTZ TIMESTAMP_LTZ(0),
	DATETIME_ISO8601 TIMESTAMP_NTZ(9),
	USER_EVENT VARCHAR(25),
	USER_LOGIN VARCHAR(100),
	IP_ADDRESS VARCHAR(100)
);

COPY INTO ED_PIPELINE_LOGS
FROM (
    SELECT 
    METADATA$FILENAME as log_file_name 
  , METADATA$FILE_ROW_NUMBER as log_file_row_id 
  , current_timestamp(0) as load_ltz 
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
)
file_format = (format_name = ff_json_logs);

list @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE;

// Event-Driven Pipelines
--  Create Your Snowpipe!
CREATE OR REPLACE PIPE PIPE_GET_NEW_FILES
auto_ingest=true
aws_sns_topic='arn:aws:sns:us-west-2:321463406630:dngw_topic'
AS 
COPY INTO ED_PIPELINE_LOGS
FROM (
    SELECT 
    METADATA$FILENAME as log_file_name 
  , METADATA$FILE_ROW_NUMBER as log_file_row_id 
  , current_timestamp(0) as load_ltz 
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
)
file_format = (format_name = ff_json_logs);

// Update the LOAD_LOGS_ENHANCED Task
-- so that it loads from the ED_PIPELINE_LOGS table instead of the PIPELINE_LOGS table
TRUNCATE AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

-- to check that the Snowpipe is running:
select parse_json(SYSTEM$PIPE_STATUS( 'ags_game_audience.raw.PIPE_GET_NEW_FILES' ));

// 🥋 Create a Stream

--create a stream that will keep track of changes to the table
create or replace stream ags_game_audience.raw.ed_cdc_stream 
on table AGS_GAME_AUDIENCE.RAW.ED_PIPELINE_LOGS;

--look at the stream you created
show streams;

--check to see if any changes are pending (expect FALSE the first time you run it)
--after the Snowpipe loads a new file, expect to see TRUE
select system$stream_has_data('ed_cdc_stream');


// 🥋 View Our Stream Data

--query the stream
select * 
from ags_game_audience.raw.ed_cdc_stream; 

--check to see if any changes are pending
select system$stream_has_data('ed_cdc_stream');

--if your stream remains empty for more than 10 minutes, make sure your PIPE is running
select SYSTEM$PIPE_STATUS('PIPE_GET_NEW_FILES');

--if you need to pause or unpause your pipe
alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = true;
alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = false;

// 🥋 Process the Rows from the Stream
--make a note of how many rows are in the stream
select * 
from ags_game_audience.raw.ed_cdc_stream; -- 10 rows

 
--process the stream by using the rows in a merge 
MERGE INTO AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED e
USING (
        SELECT cdc.ip_address 
        , cdc.user_login as GAMER_NAME
        , cdc.user_event as GAME_EVENT_NAME
        , cdc.datetime_iso8601 as GAME_EVENT_UTC
        , city
        , region
        , country
        , timezone as GAMER_LTZ_NAME
        , CONVERT_TIMEZONE( 'UTC',timezone,cdc.datetime_iso8601) as game_event_ltz
        , DAYNAME(game_event_ltz) as DOW_NAME
        , TOD_NAME
        from ags_game_audience.raw.ed_cdc_stream cdc
        JOIN ipinfo_geoloc.demo.location loc 
        ON ipinfo_geoloc.public.TO_JOIN_KEY(cdc.ip_address) = loc.join_key
        AND ipinfo_geoloc.public.TO_INT(cdc.ip_address) 
        BETWEEN start_ip_int AND end_ip_int
        JOIN AGS_GAME_AUDIENCE.RAW.TIME_OF_DAY_LU tod
        ON HOUR(game_event_ltz) = tod.hour
      ) r
ON r.GAMER_NAME = e.GAMER_NAME
AND r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
AND r.GAME_EVENT_NAME = e.GAME_EVENT_NAME 
WHEN NOT MATCHED THEN 
INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME)
        VALUES
        (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME);
 
--Did all the rows from the stream disappear? 
select * 
from ags_game_audience.raw.ed_cdc_stream; 

// 🥋 Create a CDC-Fueled, Time-Driven Task
-- Create a new task that uses the MERGE you just tested
create or replace task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED
	USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE='XSMALL'
	SCHEDULE = '5 minutes'
    WHEN            -- Add A Stream Dependency 
        system$stream_has_data('ed_cdc_stream') 
	as 
MERGE INTO AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED e
USING (
        SELECT cdc.ip_address 
        , cdc.user_login as GAMER_NAME
        , cdc.user_event as GAME_EVENT_NAME
        , cdc.datetime_iso8601 as GAME_EVENT_UTC
        , city
        , region
        , country
        , timezone as GAMER_LTZ_NAME
        , CONVERT_TIMEZONE( 'UTC',timezone,cdc.datetime_iso8601) as game_event_ltz
        , DAYNAME(game_event_ltz) as DOW_NAME
        , TOD_NAME
        from ags_game_audience.raw.ed_cdc_stream cdc
        JOIN ipinfo_geoloc.demo.location loc 
        ON ipinfo_geoloc.public.TO_JOIN_KEY(cdc.ip_address) = loc.join_key
        AND ipinfo_geoloc.public.TO_INT(cdc.ip_address) 
        BETWEEN start_ip_int AND end_ip_int
        JOIN AGS_GAME_AUDIENCE.RAW.TIME_OF_DAY_LU tod
        ON HOUR(game_event_ltz) = tod.hour
      ) r
ON r.GAMER_NAME = e.GAMER_NAME
AND r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
AND r.GAME_EVENT_NAME = e.GAME_EVENT_NAME 
WHEN NOT MATCHED THEN 
INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME)
        VALUES
        (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME);
        
--Resume the task so it is running
alter task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED resume;

-- if select count(*) from ags_game_audience.raw.ed_cdc_stream > 0, below returns TRUE
select system$stream_has_data('ed_cdc_stream');

//🎯 Turn Things Off
alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = true;
alter task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED suspend;

// 🎯 Create a CURATED Layer
create schema CURATED;

//🥋 Rolling Up Login and Logout Events with ListAgg

select GAMER_NAME
      , listagg(GAME_EVENT_LTZ,' / ') as login_and_logout
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED 
group by gamer_name;

//🥋 Windowed Data for Calculating Time in Game Per Player
select GAMER_NAME
       ,game_event_ltz as login 
       ,lead(game_event_ltz) 
                OVER (
                    partition by GAMER_NAME 
                    order by GAME_EVENT_LTZ
                ) as logout
       ,coalesce(datediff('mi', login, logout),0) as game_session_length
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED
order by game_session_length desc;


//  🥋 Code for the Heatgrid
--We added a case statement to bucket the session lengths
select case when game_session_length < 10 then '< 10 mins'
            when game_session_length < 20 then '10 to 19 mins'
            when game_session_length < 30 then '20 to 29 mins'
            when game_session_length < 40 then '30 to 39 mins'
            else '> 40 mins' 
            end as session_length
            ,tod_name
from (
select GAMER_NAME
       , tod_name
       ,game_event_ltz as login 
       ,lead(game_event_ltz) 
                OVER (
                    partition by GAMER_NAME 
                    order by GAME_EVENT_LTZ
                ) as logout
       ,coalesce(datediff('mi', login, logout),0) as game_session_length
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED_BU)
where logout is not null;





show users;
SELECT CURRENT_USER();

create database CAMILLAS_DB;
drop schema public;
create schema CORTEX_ANALYST;
create stage CORTEX_ANALYST_MODEL_STAGE;
create warehouse LLM_WH with warehouse_size='XSMALL';

//🥋 Create and Populate a Teams Table
create or replace table camillas_db.cortex_analyst.camillas_teams
( 
    team_id number,
    team_name varchar(50),
    kit_color varchar(20),
    coach varchar(100),
    emoji_symbol varchar(5)
);

insert into camillas_db.cortex_analyst.camillas_teams
values
(1,'Blue Sky Strikers','cerulean','Stormy McLeod', '💙☁️⚡️'),
(2,'Pitch Blazing Bombers','emerald','Kelly Groen','🌱🔥💣' ),
(3,'Solar Flashing Flares','marigold','Ravi Bahsin', '☀️🔥'),
(4,'Terracotta Tirade','terracotta','Clay Skála', '🪴💪');

//🥋 Add a Table for Tournament Match Locations
create or replace table camillas_db.cortex_analyst.match_locations
(
 location_id number, 
 location_name varchar(50)
);

insert into camillas_db.cortex_analyst.match_locations
values 
(1, 'Main Street Park - Pitch 1'),
(2, 'Main Street Park - Pitch 2'),
(3, 'Central Park - North Pitch'),
(4, 'Central Park - South Pitch');

 //🥋 Add a Table for the Tournament Schedule
 create or replace table camillas_db.cortex_analyst.match_schedule
( 
    home_team_id number,
    away_team_id number,
    location_id number,
    match_datetime timestamp_ntz  
);

insert into camillas_db.cortex_analyst.match_schedule
values
(1,2,1,'2025-06-07 08:00:00'),
(3,4,2,'2025-06-07 08:00:00'),
(2,3,3,'2025-06-07 12:00:00'),
(1,4,4,'2025-06-07 12:00:00'),
(1,3,1,'2025-06-07 16:00:00'),
(2,4,2,'2025-06-07 16:00:00')
;

create schema FORECASTING;
CREATE WAREHOUSE ML_WH WITH WAREHOUSE_SIZE = 'XSMALL';

//🥋 Create a Table to Hold Camilla's Practice Session Observations
create or replace table camillas_db.forecasting.practice_stats (
	practice_date timestamp_ntz,
	goals_scored number,
	goals_attempted number
);

list @Stage1;

CREATE FILE FORMAT CAMILLAS_DB.FORECASTING.CSV_ff
  TYPE = 'CSV'
  FIELD_DELIMITER = ','
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"';

select $1, $2, $3
from @stage1/stats_collected_at_practice.csv
(file_format => CAMILLAS_DB.FORECASTING.CSV_ff);

copy into camillas_db.forecasting.practice_stats
from @stage1
files = ( 'stats_collected_at_practice.csv')
file_format = ( format_name=CAMILLAS_DB.FORECASTING.CSV_ff );

select * from practice_stats;

-- make a view that uses data from march to july for training the model 
create or replace view camillas_db.forecasting.train_model_practice_data(
	  practice_date,
	  goals_attempted,
	  goals_scored
) as
  select 
    practice_date, 
    goals_attempted,
    goals_scored
  from camillas_db.forecasting.practice_stats
  where practice_date < '2025-07-01';

-- make a view that uses data from july forward for validating the model
create or replace view camillas_db.forecasting.validate_model_practice_data(
	   practice_date,
	   goals_attempted,
	   goals_scored
) as
  select 
    practice_date, 
    goals_attempted,
    goals_scored
  from camillas_db.forecasting.practice_stats
  where practice_date >= '2025-07-01';

select * from first_goals_forecast;

// 🥋 Create a New Training Data View and Add a Day of Week Column
create or replace view camillas_db.forecasting.train_2_model_practice_data(
	practice_date,
	day_of_week,
	goals_attempted,
	goals_scored
) as
select 
practice_date,
dayname(practice_date) as day_of_week,
goals_attempted,
goals_scored
from camillas_db.forecasting.practice_stats
where practice_date < '2025-07-01';


create or replace view camillas_db.forecasting.validate_2_model_practice_data(
	   practice_date,
       day_of_week,
	   goals_attempted,
	   goals_scored
) as
  select 
    practice_date, 
    dayname(practice_date) as day_of_week,
    goals_attempted,
    goals_scored
  from camillas_db.forecasting.practice_stats
  where practice_date >= '2025-07-01';


select practice_date, goals_scored as actual, null as forecast_1, NULL as forecast_2
    from train_2_model_practice_data
UNION ALL
select ts as practice_date, NULL as actual, forecast as forecast_1, NULL as forecast_2
    from first_goals_forecast
UNION ALL    
select ts as practice_date, NULL as actual, null as forecast_1, forecast as forecast_2
    from second_goals_forecast;

CREATE SCHEMA CAMILLAS_DB.CLASSIFICATION;

create or replace table camillas_db.classification.train_player_position (
	player_id number(38,0),
	position_code varchar(1),
	game number(38,0),
	minutes_played number(38,0),
	goals number(38,0),
	assists number(38,0),
	shots number(38,0),
	passes number(38,0),
	sprint_distance number(38,0),
	saves number(38,0),
	dribbles number(38,0),
	blocks number(38,0),
	claims number(38,0)
);
 

CREATE FILE FORMAT camillas_db.classification.CSV_ff
  TYPE = 'CSV'
  FIELD_DELIMITER = ','
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"';


copy into camillas_db.classification.train_player_position
from @stage1
files = ( 'train_player_positions.csv')
file_format = ( format_name=camillas_db.classification.CSV_ff );


create or replace table camillas_db.classification.unclassified_player_positions (
	player_id number(38,0),
	game_id number(38,0),
	mins_played number(38,0),
	goals_made number(38,0),
	assists number(38,0),
	shots number(38,0),
	passes number(38,0),
	sprint_distance number(38,0),
	saves number(38,0),
	dribbles number(38,0),
	blocks number(38,0),
	claims number(38,0)
);

copy into camillas_db.classification.unclassified_player_positions
from @stage1
files = ( 'unclassified_player_data.csv')
file_format = ( format_name=camillas_db.classification.CSV_ff );



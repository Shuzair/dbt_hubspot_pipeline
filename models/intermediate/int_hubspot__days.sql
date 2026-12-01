-- One row per day, from the day the first deal was created to the last full day of data.
-- day_end is the midnight that ends the day: "the pipeline on a day" means the pipeline
-- at that moment.
--
-- generate_series is how DuckDB lists the days. Another warehouse would use its own
-- date table here; nothing else in the project depends on it.

with bounds as (

    select
        (select cast(min(created_at) as date) from {{ ref('int_hubspot__valid_deals') }}) as first_day,
        (select last_full_day from {{ ref('int_hubspot__data_as_of') }})                  as last_day

),

days as (

    select
        cast(unnest(generate_series(cast(first_day as timestamp), cast(last_day as timestamp), interval 1 day)) as date) as date_day
    from bounds

)

select
    date_day,
    cast(date_day as timestamp) + interval 1 day as day_end
from days

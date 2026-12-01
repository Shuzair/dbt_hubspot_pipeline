-- One row: how far the data goes.
--   as_of_at       when the data was last loaded
--   last_full_day  the last day the data covers from start to end (the day before the load)
-- Every "as of today" in the marts uses this row and not the clock, so a rebuild next
-- week gives the same numbers for the same data.

select
    max(synced_at)                                        as as_of_at,
    cast(max(synced_at) - interval 1 day as date)         as last_full_day
from {{ ref('stg_hubspot__deals') }}

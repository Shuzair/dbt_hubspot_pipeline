-- The last day of the daily pipeline is rebuilt from history. The open deals in the
-- deal table come straight from HubSpot's current values. In the demo the data is loaded
-- at midnight, so the end of the last full day and the current values are the same
-- moment, and the two must list the same deals with the same stage, owner and amount.
-- With a load at another time of day there are hours between the two. A deal that
-- changed in those hours would be listed here with nothing wrong in the models.

with latest as (

    select *
    from {{ ref('fct_pipeline_daily') }}
    where date_day = (select max(date_day) from {{ ref('fct_pipeline_daily') }})

),

open_deals as (

    select deal_id, stage_id, owner_id, amount
    from {{ ref('fct_deals') }}
    where is_open

)

select
    coalesce(latest.deal_id, open_deals.deal_id) as deal_id,
    latest.stage_id     as stage_from_history,
    open_deals.stage_id as stage_on_deal,
    latest.owner_id     as owner_from_history,
    open_deals.owner_id as owner_on_deal,
    latest.amount       as amount_from_history,
    open_deals.amount   as amount_on_deal
from latest
full outer join open_deals
    on open_deals.deal_id = latest.deal_id
where latest.deal_id is null
   or open_deals.deal_id is null
   or latest.stage_id <> open_deals.stage_id
   or latest.owner_id is distinct from open_deals.owner_id
   or latest.amount is distinct from open_deals.amount

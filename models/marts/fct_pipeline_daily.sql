-- One row per day per deal that was open at the end of that day, with the stage, the
-- owner and the amount it had at that moment.
--
-- This is the pipeline as it really was on each day. It is rebuilt from HubSpot's history,
-- so a deal whose amount or owner changed later still shows what it showed then.

with days as (

    select * from {{ ref('int_hubspot__days') }}

),

stays as (

    select stays.*
    from {{ ref('int_hubspot__deal_stage_periods') }} as stays
    inner join {{ ref('int_hubspot__valid_deals') }} as deals
        on deals.deal_id = stays.deal_id
    where not stays.is_closed

),

owners as (

    select deal_id, cast(property_value as bigint) as owner_id, valid_from, valid_to
    from {{ ref('int_hubspot__deal_property_periods') }}
    where property_name = 'hubspot_owner_id'

),

amounts as (

    select deal_id, cast(property_value as decimal(18, 2)) as amount, valid_from, valid_to
    from {{ ref('int_hubspot__deal_property_periods') }}
    where property_name = 'amount'

)

select
    days.date_day,
    stays.deal_id,
    stays.stage_id,
    stays.stage_label,
    stays.stage_order,
    stays.probability                             as stage_probability,
    owners.owner_id,
    amounts.amount,
    round(amounts.amount * stays.probability, 2)  as weighted_amount
from days
inner join stays
    on stays.entered_at < days.day_end
   and (stays.exited_at is null or stays.exited_at >= days.day_end)
left join owners
    on owners.deal_id = stays.deal_id
   and owners.valid_from < days.day_end
   and (owners.valid_to is null or owners.valid_to >= days.day_end)
left join amounts
    on amounts.deal_id = stays.deal_id
   and amounts.valid_from < days.day_end
   and (amounts.valid_to is null or amounts.valid_to >= days.day_end)

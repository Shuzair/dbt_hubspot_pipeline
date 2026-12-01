-- One row per deal, as it is now, with what its history says about how it got there.

with deals as (

    select * from {{ ref('int_hubspot__valid_deals') }}

),

stay_facts as (

    select
        deal_id,
        count(*)                                                     as stage_stays,
        max(case when not is_closed then stage_order end)            as furthest_open_stage_order,
        sum(stages_skipped)                                          as stages_skipped,
        sum(case when is_backward_move then 1 else 0 end)            as backward_moves,
        sum(case when is_reopening then 1 else 0 end)                as times_reopened,
        max(case when is_current and is_closed then entered_at end)  as closed_at,
        bool_or(stay_number = 1 and is_closed)                       as was_logged_closed
    from {{ ref('int_hubspot__deal_stage_periods') }}
    group by deal_id

),

owner_facts as (

    select
        deal_id,
        count(*) - 1                                                              as owner_changes,
        max(case when is_first_value then cast(property_value as bigint) end)     as first_owner_id
    from {{ ref('int_hubspot__deal_property_periods') }}
    where property_name = 'hubspot_owner_id'
    group by deal_id

),

amount_facts as (

    select
        deal_id,
        count(*) - 1                                                                      as amount_changes,
        max(case when is_first_value then cast(property_value as decimal(18, 2)) end)     as first_amount
    from {{ ref('int_hubspot__deal_property_periods') }}
    where property_name = 'amount'
    group by deal_id

),

primary_companies as (

    -- A deal can be linked to several companies. Only the primary one is taken, so the
    -- join below cannot turn one deal into two rows.
    select deal_id, min(company_id) as company_id
    from {{ ref('stg_hubspot__deal_companies') }}
    where is_primary
    group by deal_id

),

joined as (

    select
        deals.deal_id,
        deals.deal_name,
        deals.pipeline_id,
        deals.stage_id,
        stages.stage_label,
        stages.stage_order,
        deals.deal_type,
        deals.deal_source,
        primary_companies.company_id,
        deals.owner_id,
        owner_facts.first_owner_id,
        coalesce(owner_facts.owner_changes, 0)   as owner_changes,

        deals.created_at,
        cast(deals.created_at as date)           as created_date,
        stages.is_closed,
        not stages.is_closed                     as is_open,
        stages.is_closed_won                     as is_won,
        stages.is_closed_lost                    as is_lost,

        -- HubSpot has one close date field. On an open deal it is a guess; on a closed deal it is the date.
        case when stages.is_closed then deals.close_date end      as close_date,
        case when not stages.is_closed then deals.close_date end  as expected_close_date,
        stay_facts.closed_at,

        deals.amount,
        cast(deals.amount / 12 as decimal(18, 2)) as monthly_amount,
        deals.amount is null                     as is_missing_amount,
        amount_facts.first_amount,
        coalesce(amount_facts.amount_changes, 0) as amount_changes,
        stages.probability                       as stage_probability,
        case when not stages.is_closed then round(deals.amount * stages.probability, 2) end as weighted_amount,

        stay_facts.stage_stays,
        stay_facts.furthest_open_stage_order,
        coalesce(stay_facts.stages_skipped, 0)   as stages_skipped,
        coalesce(stay_facts.backward_moves, 0)   as backward_moves,
        coalesce(stay_facts.times_reopened, 0)   as times_reopened,
        coalesce(stay_facts.was_logged_closed, false) as was_logged_closed,
        deals.closed_lost_reason
    from deals
    left join {{ ref('stg_hubspot__pipeline_stages') }} as stages
        on stages.stage_id = deals.stage_id
    left join stay_facts
        on stay_facts.deal_id = deals.deal_id
    left join owner_facts
        on owner_facts.deal_id = deals.deal_id
    left join amount_facts
        on amount_facts.deal_id = deals.deal_id
    left join primary_companies
        on primary_companies.deal_id = deals.deal_id

)

select
    joined.*,

    -- A deal that was typed in after it had closed never went through the pipeline. It is
    -- a real sale, but it says nothing about how long selling takes or how often it works.
    is_closed and not was_logged_closed as closed_through_pipeline,

    -- Which deals the win rate counts: the closed deals that went through the pipeline.
    -- An open deal has no result yet. A deal typed in after it had closed is always a win,
    -- because nobody types in a deal they lost, so counting it would lift the rate without
    -- anyone having sold better. The win rate is the won deals among the rows where this
    -- is true, divided by all the rows where it is true.
    is_closed and not was_logged_closed as counts_in_win_rate,

    -- From the create date to the close date, which is how HubSpot describes its own
    -- "Days to close". Left empty for a deal typed in after it had closed: its create date
    -- is the day it was typed in, so the difference is zero or negative and is not a
    -- length of time. An average over this column therefore leaves those deals out by
    -- itself. The column is filled for lost deals as well as won ones: the days-to-close
    -- numbers in the monthly table are for won deals, so add is_won to match them.
    case when is_closed and not was_logged_closed
        then {{ dbt.datediff('created_date', 'close_date', 'day') }} end as days_to_close,

    -- How many days the close date lies before the day HubSpot recorded the close.
    case when is_closed then {{ dbt.datediff('close_date', 'cast(closed_at as date)', 'day') }} end as days_closed_before_recorded,

    -- Set back by hand: the deal went through the pipeline, and its close date was then
    -- moved more than a week before the day it was closed. A typed-in deal is not counted
    -- here; its early close date is simply when it closed.
    coalesce(is_closed and not was_logged_closed
             and {{ dbt.datediff('close_date', 'cast(closed_at as date)', 'day') }} > 7, false) as is_close_date_set_back,

    -- Still open although the expected close date is not after the last day of data.
    coalesce(is_open and expected_close_date <= as_of.last_full_day, false) as is_overdue

from joined
cross join {{ ref('int_hubspot__data_as_of') }} as as_of

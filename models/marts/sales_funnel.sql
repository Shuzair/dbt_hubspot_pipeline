-- One row per deal source and open stage: how many closed deals got that far, how many
-- went further, and how many were lost there.
--
-- Only closed deals that went through the pipeline are counted. An open deal has not
-- finished its way through the stages, and counting it would make every later stage look
-- worse than it is. A deal typed in after it closed was never in a stage at all.
-- A deal "reached" a stage when it was in that stage or in a later one, or was won.
-- Counting it that way keeps a deal that jumped over a stage in the funnel.

with deals as (

    select *
    from {{ ref('fct_deals') }}
    where closed_through_pipeline

),

stages as (

    select * from {{ ref('dim_pipeline_stages') }} where not is_closed

),

counted as (

    select
        deals.deal_source,
        stages.stage_id,
        stages.stage_label,
        stages.stage_order,
        sum(case when deals.is_won or deals.furthest_open_stage_order >= stages.stage_order then 1 else 0 end) as deals_reached,
        sum(case when deals.is_won or deals.furthest_open_stage_order > stages.stage_order then 1 else 0 end)  as deals_moved_on,
        sum(case when deals.is_lost and deals.furthest_open_stage_order = stages.stage_order then 1 else 0 end) as deals_lost_here,
        sum(case when deals.is_won then 1 else 0 end)                                                         as deals_won
    from deals
    cross join stages
    group by 1, 2, 3, 4

)

select
    deal_source,
    stage_id,
    stage_label,
    stage_order,
    deals_reached,
    deals_moved_on,
    deals_lost_here,
    deals_won,
    case when deals_reached > 0 then round(deals_moved_on * 1.0 / deals_reached, 4) end as conversion_to_next_stage,
    case when deals_reached > 0 then round(deals_won * 1.0 / deals_reached, 4) end      as win_rate_from_stage
from counted

-- The funnel, deal by deal: one row per deal and open stage the deal got as far as.
-- sales_funnel counts the same deals in the same way, and a test fails if the two disagree.
--
-- Only closed deals that went through the pipeline are here, as in the funnel.
-- A deal got as far as a stage when it was in that stage or in a later one, or was won.
-- So a deal that jumped over a stage has a row for that stage too, with was_in_stage false,
-- and a won deal has a row for every open stage.

with deals as (

    select *
    from {{ ref('fct_deals') }}
    where closed_through_pipeline

),

stages as (

    select * from {{ ref('dim_pipeline_stages') }} where not is_closed

),

stays as (

    -- A deal can be in the same stage more than once. One row per deal and stage is enough here.
    select distinct deal_id, stage_id
    from {{ ref('fct_deal_stage_history') }}

)

select
    deals.deal_id,
    deals.deal_source,
    stages.stage_id,
    stages.stage_label,
    stages.stage_order,
    stays.deal_id is not null                                                as was_in_stage,
    deals.is_won or deals.furthest_open_stage_order > stages.stage_order     as moved_on,
    deals.is_lost and deals.furthest_open_stage_order = stages.stage_order   as was_lost_here,
    deals.is_won
from deals
cross join stages
left join stays
    on stays.deal_id = deals.deal_id
   and stays.stage_id = stages.stage_id
where deals.is_won
   or deals.furthest_open_stage_order >= stages.stage_order

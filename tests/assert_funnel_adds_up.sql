-- Two things must hold in the funnel, for every deal source:
--   1. every deal that reached a stage either went further or was lost there;
--   2. a later stage never has more deals than the stage before it.
-- Both follow from the way the funnel counts, as long as every closed deal is either won
-- or lost. So this test guards a later change to that counting. Whether the counts are
-- the right ones is checked from outside dbt, by scripts/check_demo.py.

with funnel as (

    select
        *,
        lag(deals_reached) over (partition by deal_source order by stage_order) as reached_stage_before
    from {{ ref('sales_funnel') }}

)

select *
from funnel
where deals_reached <> deals_moved_on + deals_lost_here
   or deals_reached > reached_stage_before

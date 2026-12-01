-- The funnel and the monthly table count the same deals in two different ways.
-- Over the whole period they must agree on how many deals went through the pipeline
-- and how many of those were won, so both give the same overall win rate.

with funnel as (

    select
        sum(deals_reached) as deals_closed,
        sum(deals_won)     as deals_won
    from {{ ref('sales_funnel') }}
    where stage_order = 0

),

monthly as (

    select
        sum(deals_won_through_pipeline + deals_lost_through_pipeline) as deals_closed,
        sum(deals_won_through_pipeline)                               as deals_won
    from {{ ref('sales_metrics_monthly') }}

)

select
    funnel.deals_closed  as funnel_deals_closed,
    monthly.deals_closed as monthly_deals_closed,
    funnel.deals_won     as funnel_deals_won,
    monthly.deals_won    as monthly_deals_won
from funnel
cross join monthly
where funnel.deals_closed <> monthly.deals_closed
   or funnel.deals_won <> monthly.deals_won

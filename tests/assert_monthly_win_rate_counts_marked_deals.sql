-- The win rate in the monthly table counts exactly the deals that fct_deals marks with
-- counts_in_win_rate. The mark is what somebody reading the deal table goes by. If the
-- monthly table ever counted other deals, the two tables would give two win rates for
-- the same month. Today the monthly table goes by closed_through_pipeline, which marks
-- the same deals, so this guards a later change to either of the two.

with marked as (

    select
        cast(date_trunc('month', close_date) as date)  as month_start,
        sum(case when is_won then 1 else 0 end)        as deals_won,
        sum(case when is_lost then 1 else 0 end)       as deals_lost
    from {{ ref('fct_deals') }}
    where counts_in_win_rate
    group by 1

)

select
    monthly.month_start,
    monthly.deals_won_through_pipeline,
    marked.deals_won                     as marked_deals_won,
    monthly.deals_lost_through_pipeline,
    marked.deals_lost                    as marked_deals_lost
from {{ ref('sales_metrics_monthly') }} as monthly
left join marked
    on marked.month_start = monthly.month_start
where monthly.deals_won_through_pipeline <> coalesce(marked.deals_won, 0)
   or monthly.deals_lost_through_pipeline <> coalesce(marked.deals_lost, 0)

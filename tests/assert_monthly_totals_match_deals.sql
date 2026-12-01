-- The monthly table must add up to the deal table: no deal lost or counted twice
-- on the way from one to the other.

with monthly as (

    select
        sum(deals_created)  as deals_created,
        sum(deals_won)      as deals_won,
        sum(deals_lost)     as deals_lost,
        sum(amount_won)     as amount_won
    from {{ ref('sales_metrics_monthly') }}

),

deals as (

    select
        count(*)                                  as deals_created,
        sum(case when is_won then 1 else 0 end)   as deals_won,
        sum(case when is_lost then 1 else 0 end)  as deals_lost,
        coalesce(sum(case when is_won then amount end), 0) as amount_won
    from {{ ref('fct_deals') }}

)

select
    monthly.deals_created  as monthly_deals_created,
    deals.deals_created    as deals_created,
    monthly.deals_won      as monthly_deals_won,
    deals.deals_won        as deals_won,
    monthly.deals_lost     as monthly_deals_lost,
    deals.deals_lost       as deals_lost,
    monthly.amount_won     as monthly_amount_won,
    deals.amount_won       as amount_won
from monthly
cross join deals
where monthly.deals_created <> deals.deals_created
   or monthly.deals_won <> deals.deals_won
   or monthly.deals_lost <> deals.deals_lost
   or monthly.amount_won <> deals.amount_won

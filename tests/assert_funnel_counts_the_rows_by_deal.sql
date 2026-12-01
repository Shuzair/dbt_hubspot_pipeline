-- sales_funnel and sales_funnel_by_deal are the same funnel: one as counts, one as the deals
-- behind the counts. For every deal source and stage the rows by deal must add up to the
-- funnel's numbers. If they ever did not, a count in the funnel could not be traced back
-- to its deals, and the two tables would give two answers to the same question.

with by_deal as (

    select
        deal_source,
        stage_id,
        count(*)                                        as deals_reached,
        sum(case when moved_on then 1 else 0 end)       as deals_moved_on,
        sum(case when was_lost_here then 1 else 0 end)  as deals_lost_here,
        sum(case when is_won then 1 else 0 end)         as deals_won
    from {{ ref('sales_funnel_by_deal') }}
    group by 1, 2

)

select
    coalesce(funnel.deal_source, by_deal.deal_source)  as deal_source,
    coalesce(funnel.stage_id, by_deal.stage_id)        as stage_id,
    funnel.deals_reached,
    by_deal.deals_reached                              as rows_by_deal,
    funnel.deals_moved_on,
    by_deal.deals_moved_on                             as moved_on_by_deal,
    funnel.deals_lost_here,
    by_deal.deals_lost_here                            as lost_here_by_deal,
    funnel.deals_won,
    by_deal.deals_won                                  as won_by_deal
from {{ ref('sales_funnel') }} as funnel
full outer join by_deal
    on by_deal.deal_source = funnel.deal_source
   and by_deal.stage_id = funnel.stage_id
where coalesce(funnel.deals_reached, 0) <> coalesce(by_deal.deals_reached, 0)
   or coalesce(funnel.deals_moved_on, 0) <> coalesce(by_deal.deals_moved_on, 0)
   or coalesce(funnel.deals_lost_here, 0) <> coalesce(by_deal.deals_lost_here, 0)
   -- deals_won is the same on every funnel row of a source, so it is compared only where
   -- the stage has rows by deal.
   or (by_deal.stage_id is not null and coalesce(funnel.deals_won, 0) <> by_deal.deals_won)

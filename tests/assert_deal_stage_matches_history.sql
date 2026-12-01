-- The stage on the deal must be the stage its history ends in.
-- A row here means the deal table and the stage history disagree, and every number
-- built on the history would be wrong for that deal.

select
    deals.deal_id,
    deals.stage_id      as stage_on_deal,
    history.stage_id    as stage_in_history
from {{ ref('fct_deals') }} as deals
left join {{ ref('fct_deal_stage_history') }} as history
    on history.deal_id = deals.deal_id
   and history.is_current
where history.stage_id is null
   or history.stage_id <> deals.stage_id
